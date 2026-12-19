import SwiftUI

// MARK: - Chat View

/// Modern flagship chat view for Korah AI tutor
struct ChatView: View {
    @State private var viewModel = ChatViewModel()
    @State private var showImagePicker = false
    @State private var showImageSourceSheet = false
    @State private var imageSource: UIImagePickerController.SourceType = .photoLibrary
    @State private var showClearAlert = false
    @State private var showCameraMode = false
    @State private var cameraIsReady = false
    @State private var showHistory = false

    private let modeAnimation = Animation.easeInOut(duration: 0.3)

    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                ZStack {
                    chatContent
                        .opacity(showCameraMode ? 0 : 1)

                    if showCameraMode {
                        cameraMode
                            .transition(.opacity)
                    }
                }

                // One header above both modes so the toggle slides instead of cross-fading
                header
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    // MARK: - Chat Content

    private var chatContent: some View {
        VStack(spacing: 0) {
            // Room for the header overlaid in body
            Color.clear.frame(height: ChatHeaderBar.height)

            // Messages list or empty state
                if viewModel.isEmpty {
                    emptyState
                } else {
                    messagesList
                }
                
                // Typing indicator
                if viewModel.isLoading && !viewModel.isStreaming {
                    TypingIndicatorView()
                        .padding(.bottom, Spacing.sm)
                        .transition(.scale.combined(with: .opacity))
                }
                
                // Contextual suggestion chips (only during an active chat)
                if !viewModel.isEmpty && !viewModel.suggestions.isEmpty && !viewModel.isLoading {
                    SuggestionChipsView(suggestions: viewModel.suggestions) { suggestion in
                        viewModel.sendSuggestion(suggestion)
                    }
                    .padding(.vertical, Spacing.xs)
                }
                
                // Composer
                ComposerView(
                    text: $viewModel.inputText,
                    selectedImage: $viewModel.selectedImage,
                    isLoading: viewModel.isLoading,
                    onSend: { viewModel.sendMessage() },
                    onAttachment: { showImageSourceSheet = true },
                    onStopStreaming: { viewModel.stopStreaming() },
                    isStreaming: viewModel.isStreaming
                )
            }
            .kBackground(withStars: true)
            .overlay {
                if showClearAlert {
                    DeleteChatConfirmView(
                        onCancel: {
                            withAnimation(KAnimation.quick) { showClearAlert = false }
                        },
                        onDelete: {
                            viewModel.clearChat()
                            withAnimation(KAnimation.quick) { showClearAlert = false }
                        }
                    )
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
            .confirmationDialog("Add Image", isPresented: $showImageSourceSheet) {
                Button("Take Photo") {
                    imageSource = .camera
                    showImagePicker = true
                }
                Button("Choose from Library") {
                    imageSource = .photoLibrary
                    showImagePicker = true
                }
                Button("Cancel", role: .cancel) {}
            }
            .sheet(isPresented: $showImagePicker) {
                ImagePickerView(
                    selectedImage: $viewModel.selectedImage,
                    sourceType: imageSource
                )
            }
            .sheet(isPresented: $showHistory) {
                ChatHistoryView(
                    onSelectConversation: { conversation in
                        viewModel.loadConversation(conversation)
                    },
                    onDismiss: { showHistory = false }
                )
            }
    }

    // MARK: - Camera Mode

    private var cameraMode: some View {
        ZStack(alignment: .top) {
            CustomCameraView(
                onPhotoCaptured: { image in
                    // Drop the capture into the composer so the user can add a
                    // question before sending — don't fire the message off yet.
                    viewModel.selectedImage = image
                    withAnimation(KAnimation.quick) { showCameraMode = false }
                },
                onDismiss: {
                    withAnimation(KAnimation.quick) { showCameraMode = false }
                },
                onCameraReady: { ready in
                    cameraIsReady = ready
                }
            )
            .ignoresSafeArea()

            // Center crosshair once the preview is live
            if cameraIsReady {
                Image("crosshare")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 50, height: 50)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
    }

    // MARK: - Header

    /// Shared Liquid Glass header, used in both chat and camera modes. Carries
    /// the Camera / Chat toggle; new-chat and delete actions hide in camera mode.
    private var header: some View {
        ChatHeaderBar(
            onHistory: { showHistory = true },
            showCameraMode: showCameraMode,
            onSelectCamera: {
                hideKeyboard()
                withAnimation(modeAnimation) { showCameraMode = true }
                Haptics.selection()
            },
            onSelectChat: {
                withAnimation(modeAnimation) { showCameraMode = false }
                Haptics.selection()
            },
            onNewChat: { viewModel.clearChat() },
            onDelete: { withAnimation(KAnimation.quick) { showClearAlert = true } },
            deleteDisabled: viewModel.isEmpty
        )
    }

    // MARK: - Empty State
    
    private var emptyState: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                Spacer(minLength: 48)

                // Hero brand mark
                Image("newlogo12")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 112, height: 112)

                // Title
                VStack(spacing: Spacing.xs) {
                    Text("Ask me anything")
                        .font(.kTitle)
                        .foregroundStyle(Color.kTextPrimary)

                    Text("Any domain, strategy, problem, or equation. I got you.")
                        .font(.kSubheadline)
                        .foregroundStyle(Color.kTextSecondary)
                }
                .multilineTextAlignment(.center)

                // Category-colored starter cards
                VStack(spacing: Spacing.sm) {
                    ForEach(SATStarter.all) { starter in
                        SATStarterCard(starter: starter) {
                            viewModel.sendSuggestion(ChatSuggestion(starter.prompt))
                        }
                    }
                }
                .padding(.top, Spacing.xs)

                Spacer(minLength: Spacing.lg)
            }
            .padding(.horizontal, Spacing.lg)
        }
    }
    
    // MARK: - Messages List
    
    private var messagesList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: Spacing.md) {
                    ForEach(viewModel.messages) { message in
                        MessageBubbleView(
                            message: message,
                            onCopy: { viewModel.copyMessage(message) },
                            onRetry: { viewModel.retryLastMessage() }
                        )
                        .id(message.id)
                    }
                }
                .padding(.vertical, Spacing.md)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: viewModel.lastMessageID) { _, newID in
                if let id = newID, viewModel.isAtBottom {
                    withAnimation(KAnimation.smooth) {
                        proxy.scrollTo(id, anchor: .bottom)
                    }
                }
            }
            .onTapGesture {
                hideKeyboard()
            }
        }
    }
    
    private func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Chat Header Bar

/// Header with no bar behind it: chat-history button, centered Chat / Camera
/// toggle, and new-chat / delete actions, each a standalone box. In camera
/// mode the actions fade out and only the toggle remains.
private struct ChatHeaderBar: View {
    /// Total height the header occupies, so chat content can reserve the space.
    static let height: CGFloat = 64

    let onHistory: () -> Void
    let showCameraMode: Bool
    let onSelectCamera: () -> Void
    let onSelectChat: () -> Void
    let onNewChat: () -> Void
    let onDelete: () -> Void
    let deleteDisabled: Bool

    @Namespace private var toggleNamespace

    var body: some View {
        ZStack {
            // Centered Chat / Camera switcher
            modeToggle

            // Side actions
            HStack(spacing: Spacing.xs) {
                iconButton("clock.arrow.circlepath", tint: Color.kTextPrimary, action: onHistory)
                    .accessibilityLabel("Chat history")

                Spacer()

                iconButton("square.and.pencil", tint: Color.kTextPrimary, action: onNewChat)
                    .accessibilityLabel("New chat")

                iconButton(
                    "trash",
                    tint: deleteDisabled ? Color.kTextTertiary : SATAccent.red.solid,
                    action: onDelete
                )
                .disabled(deleteDisabled)
                .accessibilityLabel("Delete chat")
            }
            .opacity(showCameraMode ? 0 : 1)
            .allowsHitTesting(!showCameraMode)
        }
        .padding(.horizontal, Spacing.md)
        .padding(.top, Spacing.xs)
        .padding(.bottom, Spacing.xxs)
    }

    private var modeToggle: some View {
        HStack(spacing: 4) {
            toggleSegment(title: "Chat", icon: "message.fill", active: !showCameraMode, action: onSelectChat)
            toggleSegment(title: "Camera", icon: "camera.fill", active: showCameraMode, action: onSelectCamera)
        }
        .padding(4)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(showCameraMode ? Color.black.opacity(0.6) : Color.kSurfaceElevated)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(showCameraMode ? Color.white.opacity(0.14) : Color.kBorder, lineWidth: 1)
        )
        .animation(.easeInOut(duration: 0.3), value: showCameraMode)
    }

    private func toggleSegment(title: String, icon: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))

                if active {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(1)
                        .transition(.opacity)
                }
            }
            .foregroundStyle(active ? Color.white : (showCameraMode ? Color.white.opacity(0.7) : Color.kTextSecondary))
            .padding(.horizontal, 13)
            .frame(minWidth: 48, minHeight: 44)
            .background {
                if active {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(SATAccent.blue.solid)
                        .matchedGeometryEffect(id: "modeIndicator", in: toggleNamespace)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private func iconButton(_ name: String, tint: Color, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.light()
            action()
        } label: {
            Image(systemName: name)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 52, height: 52)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.kSurfaceElevated))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(Color.kBorder, lineWidth: 1))
                .contentShape(Rectangle())
        }
    }
}

// MARK: - SAT Starter Card

/// Welcome-screen prompt tile: a flat neutral row whose icon sits on a solid
/// tile in the starter's tone, like the web quick prompt rows.
private struct SATStarterCard: View {
    let starter: SATStarter
    let action: () -> Void

    var body: some View {
        Button(action: {
            Haptics.selection()
            action()
        }) {
            HStack(spacing: Spacing.sm) {
                Image(systemName: starter.icon)
                    .font(.kHeadline)
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: CornerRadius.sm, style: .continuous).fill(starter.accent.solid))

                VStack(alignment: .leading, spacing: 2) {
                    Text(starter.title)
                        .font(.kBodyBold)
                        .foregroundStyle(Color.kTextPrimary)
                        .multilineTextAlignment(.leading)

                    Text(starter.subtitle)
                        .font(.kCaption)
                        .foregroundStyle(Color.kTextSecondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: Spacing.xs)

                Image(systemName: "chevron.right")
                    .font(.kCaption.weight(.bold))
                    .foregroundStyle(starter.accent.solid)
            }
            .padding(Spacing.md)
            .frame(maxWidth: .infinity)
            .kPanel()
        }
        .buttonStyle(KPressStyle())
    }
}

// MARK: - Delete Chat Confirmation

/// Custom "are you sure?" sheet styled like the web delete modal: a flat card
/// with a red destructive action, instead of the default system alert.
private struct DeleteChatConfirmView: View {
    let onCancel: () -> Void
    let onDelete: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.6)
                .ignoresSafeArea()
                .onTapGesture { onCancel() }

            VStack(spacing: Spacing.md) {
                Image(systemName: "trash")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(Circle().fill(SATAccent.red.solid))

                VStack(spacing: Spacing.xxs) {
                    Text("Delete this chat?")
                        .font(.kTitle3)
                        .foregroundStyle(Color.kTextPrimary)

                    Text("This will permanently clear every message in this conversation. This can't be undone.")
                        .font(.kSubheadline)
                        .foregroundStyle(Color.kTextSecondary)
                        .multilineTextAlignment(.center)
                }

                HStack(spacing: Spacing.sm) {
                    Button(action: onCancel) {
                        Text("Cancel")
                            .font(.kBodyBold)
                            .foregroundStyle(Color.kTextPrimary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.sm)
                            .background(RoundedRectangle(cornerRadius: CornerRadius.md, style: .continuous).fill(Color.kSurfaceElevated))
                            .overlay(RoundedRectangle(cornerRadius: CornerRadius.md, style: .continuous).stroke(Color.kBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button(action: onDelete) {
                        Text("Delete")
                            .font(.kBodyBold)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.sm)
                            .background(RoundedRectangle(cornerRadius: CornerRadius.md, style: .continuous).fill(SATAccent.red.solid))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, Spacing.xxs)
            }
            .padding(Spacing.xl)
            .frame(maxWidth: 360)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                    .fill(Color.kSurface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                    .stroke(Color.kBorder, lineWidth: 1)
            )
            .kShadowStrong()
            .padding(.horizontal, Spacing.xl)
        }
    }
}

// MARK: - Image Picker View

struct ImagePickerView: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    let sourceType: UIImagePickerController.SourceType
    
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePickerView
        
        init(_ parent: ImagePickerView) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

// MARK: - Preview

#Preview {
    ChatView()
}

#Preview("With Messages") {
    ChatView()
}

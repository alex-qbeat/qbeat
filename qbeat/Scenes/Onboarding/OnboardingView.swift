//
//  OnboardingView.swift
//  qbeat
//

import SwiftUI
import UniformTypeIdentifiers

struct OnboardingView: View {
    @StateObject var viewModel: OnboardingViewModel

    var body: some View {
        VStack(spacing: 32) {
            Spacer()

            Image(systemName: "waveform.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.tint)

            Text("qbeat")
                .font(.largeTitle.bold())

            stepContent

            Spacer()

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
        }
        .padding()
        .fileImporter(
            isPresented: $viewModel.showFileImporter,
            allowedContentTypes: [.audio],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                Task { await viewModel.handleFileSelection(urls: urls) }
            case .failure:
                viewModel.skipFileImport()
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch viewModel.coordinator.currentStep {
        case .welcome, .mediaPermission:
            VStack(spacing: 16) {
                Text("Access your music library to get started.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)

                Button {
                    Task { await viewModel.requestMediaAccess() }
                } label: {
                    Label("Allow Music Access", systemImage: "music.note.list")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }

        case .fileImportOffer:
            VStack(spacing: 16) {
                if viewModel.importedTrackCount > 0 {
                    Text("Found \(viewModel.importedTrackCount) tracks in your library.")
                        .font(.body)
                        .foregroundColor(.secondary)
                }

                Text("Would you like to add music from Files?")
                    .font(.body)
                    .multilineTextAlignment(.center)

                Button {
                    viewModel.userWantsFileImport()
                } label: {
                    Label("Import from Files", systemImage: "folder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button("Skip") {
                    viewModel.skipFileImport()
                }
                .foregroundColor(.secondary)
            }

        case .importing:
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text("Importing tracks...")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
        }
    }
}

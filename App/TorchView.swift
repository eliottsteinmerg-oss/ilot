import AVFoundation
import SwiftUI

/// iOS éteint la lampe d'une app en arrière-plan. Sans le raccourci, elle s'allume donc ici.
struct TorchView: View {
    let close: () -> Void
    @State private var on = false
    @State private var level: Float = 1
    @State private var available = true

    var body: some View {
        VStack(spacing: 36) {
            Spacer()
            Button { set(!on) } label: {
                Image(systemName: on ? "flashlight.on.fill" : "flashlight.off.fill")
                    .font(.system(size: 72, weight: .medium))
                    .foregroundStyle(on ? .black : .white)
                    .frame(width: 200, height: 200)
                    .background(on ? Color.yellow : Color.white.opacity(0.15), in: Circle())
                    .shadow(color: .yellow.opacity(on ? 0.5 : 0), radius: 60)
                    .contentTransition(.symbolEffect(.replace))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(on ? "Éteindre la lampe" : "Allumer la lampe")
            Text(!available ? "La lampe n’est pas disponible" : on ? "Lampe allumée" : "Lampe éteinte")
                .font(.title2.weight(.semibold))
            Slider(value: $level, in: 0.1...1) { Text("Intensité") }
                .tint(.yellow)
                .padding(.horizontal, 48)
                .disabled(!on)
                .onChange(of: level) { if on { set(true) } }
            Spacer()
            Text("Elle reste allumée tant que cet écran est ouvert. Avec le raccourci, elle s’allume sans ouvrir Îlot.")
                .font(.footnote)
                .foregroundStyle(.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            Button("Terminé") { set(false); close() }
                .font(.headline)
                .frame(minHeight: 44)
                .padding(.bottom, 12)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .onAppear { set(true) }
        .onDisappear { set(false) }
        .sensoryFeedback(.impact, trigger: on)
    }

    private func set(_ turnOn: Bool) {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch, (try? device.lockForConfiguration()) != nil else {
            available = false
            return
        }
        defer { device.unlockForConfiguration() }
        if turnOn {
            available = (try? device.setTorchModeOn(level: min(level, AVCaptureDevice.maxAvailableTorchLevel))) != nil
            withAnimation(.snappy) { on = available }
        } else {
            device.torchMode = .off
            withAnimation(.snappy) { on = false }
        }
    }
}

import AlarmKit
import AVFoundation
import SwiftUI
import UIKit

/// Vibrations. Dans l'app, celles d'UIKit ; depuis l'îlot, celles du système, qui passent peut-être en arrière-plan.
enum Haptics {
    static var enabled: Bool { UserDefaults.standard.object(forKey: "haptics") as? Bool ?? true }

    static func islandLight() { play(1519) }
    static func islandFirm() { play(1520) }
    static func islandError() { play(1521) }
    private static func play(_ sound: SystemSoundID) {
        if enabled { AudioServicesPlaySystemSound(sound) }
    }

    @MainActor static func select() { if enabled { UISelectionFeedbackGenerator().selectionChanged() } }
    @MainActor static func tap() { if enabled { UIImpactFeedbackGenerator(style: .medium).impactOccurred() } }
    @MainActor static func success() { if enabled { UINotificationFeedbackGenerator().notificationOccurred(.success) } }
}

enum Torch {
    static var isOn: Bool { AVCaptureDevice.default(for: .video)?.torchMode == .on }

    /// Renvoie le nouvel état, ou nil si iOS refuse.
    static func toggle() -> Bool? {
        guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return nil }
        let turnOn = device.torchMode != .on
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            if turnOn { try device.setTorchModeOn(level: AVCaptureDevice.maxAvailableTorchLevel) } else { device.torchMode = .off }
        } catch {
            return nil
        }
        return (device.torchMode == .on) == turnOn ? turnOn : nil
    }
}

/// Ce que l'îlot sait faire sans ouvrir l'app.
enum IslandActions {
    static func use(_ id: String) async {
        guard let item = await MenuStore.shared.item(id) else { return }
        switch item.kind {
        case .torch:
            guard let on = Torch.toggle() else { return await fail(id) }
            Haptics.islandFirm()
            await updateIsland { $0.torchOn = on; $0.failing = nil }
        case .timer:
            guard AlarmManager.shared.authorizationState == .authorized else { return await fail(id) }
            Haptics.islandLight()
            await updateIsland { $0.picksMinutes = true; $0.failing = nil }
        default:
            break
        }
    }

    /// L'icône tremble et propose de réessayer. Pas de fenêtre.
    static func fail(_ id: String) async {
        Haptics.islandError()
        for nudge in [-1, 1, -1, 1, 0] {
            await updateIsland { $0.failing = id; $0.nudge = nudge }
            try? await Task.sleep(for: .milliseconds(75))
        }
    }

    static func startTimer(_ minutes: Int) async {
        let alert = AlarmPresentation.Alert(
            title: "Minuteur terminé",
            stopButton: AlarmButton(text: "OK", textColor: .white, systemImageName: "checkmark")
        )
        let attributes = AlarmAttributes<IlotTimer>(
            presentation: AlarmPresentation(alert: alert, countdown: AlarmPresentation.Countdown(title: "Minuteur")),
            metadata: IlotTimer(),
            tintColor: .orange
        )
        do {
            _ = try await AlarmManager.shared.schedule(
                id: UUID(),
                configuration: .timer(duration: TimeInterval(minutes * 60), attributes: attributes)
            )
            Haptics.islandFirm()
            await closeIsland()
        } catch {
            await updateIsland { $0.picksMinutes = false }
            if let timer = await MenuStore.shared.groups.flatMap(\.items).first(where: { $0.kind == .timer }) {
                await fail(timer.id)
            }
        }
    }
}

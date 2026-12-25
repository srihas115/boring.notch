//  BrightnessManager.swift
//  boringNotch
//
//  Created by JeanLouis on 08/22/24.

import AppKit

private func snappedBrightness(starting: Float, delta: Float, step: Float) -> Float {
	let rawTarget = max(0, min(1, starting + delta))
	guard step > 0 else { return rawTarget }
	let snapped = (rawTarget / step).rounded() * step
	return max(0, min(1, snapped))
}

@MainActor
private final class RelativeBrightnessStepper {
	private var pendingDelta: Float = 0
	private var lastStepSize: Float = 0
	private var task: Task<Void, Never>?

	nonisolated init() {}

	func step(
		delta: Float,
		shouldUseCached: @escaping () -> Bool,
		cachedValue: @escaping () -> Float,
		fetchCurrent: @escaping () async -> Float?,
		applyValue: @escaping (Float) async -> Bool,
		onApplied: @escaping (Float) -> Void,
		onFailure: @escaping () -> Void,
		onSneakPeek: @escaping (Float) -> Void
	) {
		pendingDelta += delta
		if abs(delta) > 0 {
			lastStepSize = abs(delta)
		}
		guard task == nil else { return }

		task = Task { @MainActor [weak self] in
			guard let self else { return }
			defer { self.task = nil }

			while self.pendingDelta != 0 {
				let starting: Float
				if shouldUseCached() {
					starting = cachedValue()
				} else {
					starting = await fetchCurrent() ?? cachedValue()
				}

				let totalDelta = self.pendingDelta
				self.pendingDelta = 0
				let target = snappedBrightness(
					starting: starting,
					delta: totalDelta,
					step: self.lastStepSize
				)

				let ok = await applyValue(target)
				if ok {
					onApplied(target)
				} else {
					onFailure()
				}
				onSneakPeek(target)
			}
		}
	}

	func resetPending() {
		pendingDelta = 0
	}
}

final class BrightnessManager: ObservableObject {
	static let shared = BrightnessManager()

	@Published private(set) var rawBrightness: Float = 0
	@Published private(set) var animatedBrightness: Float = 0
	@Published private(set) var lastChangeAt: Date = .distantPast

	private let visibleDuration: TimeInterval = 1.2
	private let recentAdjustmentWindow: TimeInterval = 0.5
	private let client = XPCHelperClient.shared
	private let stepper = RelativeBrightnessStepper()

	private init() { refresh() }

	var shouldShowOverlay: Bool { Date().timeIntervalSince(lastChangeAt) < visibleDuration }

	func refresh() {
		Task { @MainActor in
			if let current = await client.currentScreenBrightness() {
				publish(brightness: current, touchDate: false)
			}
		}
	}

	@MainActor func setRelative(delta: Float) {
		stepper.step(
			delta: delta,
			shouldUseCached: { Date().timeIntervalSince(self.lastChangeAt) < self.recentAdjustmentWindow },
			cachedValue: { self.rawBrightness },
			fetchCurrent: { await self.client.currentScreenBrightness() },
			applyValue: { await self.client.setScreenBrightness($0) },
			onApplied: { self.publish(brightness: $0, touchDate: true) },
			onFailure: { self.refresh() },
			onSneakPeek: { target in
				BoringViewCoordinator.shared.toggleSneakPeek(status: true, type: .brightness, value: CGFloat(target))
			}
		)
	}

	func setAbsolute(value: Float) {
		let clamped = max(0, min(1, value))
		Task { @MainActor in
			stepper.resetPending()
			let ok = await client.setScreenBrightness(clamped)
			if ok {
				publish(brightness: clamped, touchDate: true)
			} else {
				refresh()
			}
		}
	}

	private func publish(brightness: Float, touchDate: Bool) {
		DispatchQueue.main.async {
			if self.rawBrightness != brightness || touchDate {
				if touchDate { self.lastChangeAt = Date() }
				self.rawBrightness = brightness
				self.animatedBrightness = brightness
			}
		}
	}
}

// (DisplayServices helpers moved into XPC helper)

// MARK: - Keyboard Backlight Controller
final class KeyboardBacklightManager: ObservableObject {
	static let shared = KeyboardBacklightManager()

	@Published private(set) var rawBrightness: Float = 0
	@Published private(set) var lastChangeAt: Date = .distantPast

	private let visibleDuration: TimeInterval = 1.2
	private let recentAdjustmentWindow: TimeInterval = 0.5
	private let client = XPCHelperClient.shared
	private let stepper = RelativeBrightnessStepper()

	private init() { refresh() }

	var shouldShowOverlay: Bool { Date().timeIntervalSince(lastChangeAt) < visibleDuration }

	func refresh() {
		Task { @MainActor in
			if let current = await client.currentKeyboardBrightness() {
				publish(brightness: current, touchDate: false)
			}
		}
	}

	@MainActor func setRelative(delta: Float) {
		stepper.step(
			delta: delta,
			shouldUseCached: { Date().timeIntervalSince(self.lastChangeAt) < self.recentAdjustmentWindow },
			cachedValue: { self.rawBrightness },
			fetchCurrent: { await self.client.currentKeyboardBrightness() },
			applyValue: { await self.client.setKeyboardBrightness($0) },
			onApplied: { self.publish(brightness: $0, touchDate: true) },
			onFailure: { self.refresh() },
			onSneakPeek: { target in
				BoringViewCoordinator.shared.toggleSneakPeek(
					status: true,
					type: .backlight,
					value: CGFloat(target)
				)
			}
		)
	}

	func setAbsolute(value: Float) {
		let clamped = max(0, min(1, value))
		Task { @MainActor in
			stepper.resetPending()
			let ok = await client.setKeyboardBrightness(clamped)
			if ok {
				publish(brightness: clamped, touchDate: true)
			} else {
				refresh()
			}
		}
	}

	private func publish(brightness: Float, touchDate: Bool) {
		DispatchQueue.main.async {
			if self.rawBrightness != brightness || touchDate {
				if touchDate { self.lastChangeAt = Date() }
				self.rawBrightness = brightness
			}
		}
	}
}


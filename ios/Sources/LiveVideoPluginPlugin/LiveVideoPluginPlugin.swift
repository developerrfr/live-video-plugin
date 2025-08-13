import Foundation
import AVFAudio
import Capacitor
import NodeMediaClient

/**
 * Please read the Capacitor iOS Plugin Development Guide
 * here: https://capacitorjs.com/docs/plugins/ios
 */
@objc(LiveVideoPluginPlugin)
public class LiveVideoPluginPlugin: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "LiveVideoPluginPlugin"
    public let jsName = "LiveVideoPlugin"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "echo", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "startStream", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "stopStream", returnType: CAPPluginReturnPromise)
    ]
    private let implementation = LiveVideoPlugin()
    var nodePublisher: NodePublisher?
    var previewView: UIView?
    var stopButton: UIButton?
    var switchCameraButton: UIButton?
    var minimizeButton: UIButton?
    var originalFrame: CGRect = .zero
    var isMinimized = false
    var cameraView: UIView?
  @objc func echo(_ call: CAPPluginCall) {
        let value = call.getString("value") ?? ""
        call.resolve([
            "value": implementation.echo(value)
        ])
    }
  
  @objc public func startStream(_ call: CAPPluginCall) {
        guard let streamLink = call.getString("streamLink") else {
            call.reject("Missing streamLink")
            return
        }

        DispatchQueue.main.async {
            guard let vc = self.bridge?.viewController else {
                call.reject("No view controller")
                return
            }

            let screenBounds = UIScreen.main.bounds
            let preview = UIView(frame: screenBounds)
            preview.backgroundColor = .black
            self.previewView = preview
            self.originalFrame = screenBounds
          
            let cameraVw = UIView(frame: preview.bounds)
            cameraVw.autoresizingMask = [.flexibleWidth, .flexibleHeight]
            preview.addSubview(cameraVw)
            self.cameraView = cameraVw
            // Stop Button
            let stopBtn = UIButton(type: .custom)
            stopBtn.frame = CGRect(x: (screenBounds.width - 56) / 2, y: screenBounds.height - 72, width: 56, height: 56)
            stopBtn.setImage(UIImage(named: "StopIcon"), for: .normal)
            stopBtn.tintColor = .white
            stopBtn.addTarget(self, action: #selector(self.stop), for: .touchUpInside)
            preview.addSubview(stopBtn)
            self.stopButton = stopBtn

            // Switch Camera Button
            let switchBtn = UIButton(type: .custom)
            switchBtn.frame = CGRect(x: screenBounds.width - 72, y: screenBounds.height - 72, width: 56, height: 56)
            switchBtn.setImage(UIImage(named: "CameraSwitch"), for: .normal)
            switchBtn.tintColor = .white
            switchBtn.addTarget(self, action: #selector(self.switchCamera), for: .touchUpInside)
            preview.addSubview(switchBtn)
            self.switchCameraButton = switchBtn

            // Minimize Button
            let minBtn = UIButton(type: .custom)
            minBtn.frame = CGRect(x: 24, y: screenBounds.height - 72, width: 56, height: 56)
            minBtn.setImage(UIImage(named: "MinimizeIcon"), for: .normal)
            minBtn.tintColor = .white
            minBtn.addTarget(self, action: #selector(self.toggleMinimize), for: .touchUpInside)
            preview.addSubview(minBtn)
            self.minimizeButton = minBtn

            // Live indicator (optional)
            let liveBtn = UIButton(type: .custom)
            liveBtn.frame = CGRect(x: screenBounds.width - 72, y: 24, width: 56, height: 56)
            liveBtn.setImage(UIImage(named: "LiveIcon"), for: .normal)
            liveBtn.tintColor = .red
            preview.addSubview(liveBtn)

            preview.bringSubviewToFront(stopBtn)
          
            vc.view.addSubview(preview)

            // Touch drag support
            let panGesture = UIPanGestureRecognizer(target: self, action: #selector(self.handlePan(_:)))
            preview.addGestureRecognizer(panGesture)

            
            // Setup publisher
            let publisher = NodePublisher()
            publisher.attach(cameraVw)
            publisher.setAudioParamWithCodec(Int32(NMC_CODEC_ID_AAC), profile: Int32(NMC_PROFILE_AUTO), samplerate: 48000, channels: 1, bitrate: 64000)
            publisher.videoOrientation = UInt(VIDEO_ORIENTATION_PORTRAIT)
            publisher.setVideoParamWithCodec(Int32(NMC_CODEC_ID_H264), profile: Int32(NMC_PROFILE_AUTO), width: 480, height: 854, fps: 30, bitrate: 1_000_000)
            publisher.openCamera(false)
            publisher.start(streamLink)

            self.nodePublisher = publisher
          
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(self.handleAudioSessionInterruption),
                name: AVAudioSession.interruptionNotification,
                object: nil
            )
            call.resolve()
        }
    }

    @objc public func stopStream(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            self.stop()
            call.resolve()
        }
    }

    @objc private func stop() {
      if nodePublisher != nil {
        
        nodePublisher?.stop()
        nodePublisher?.detachView()
        nodePublisher?.closeCamera()
        previewView?.removeFromSuperview()
        previewView = nil
        stopButton = nil
        switchCameraButton = nil
        minimizeButton = nil
        notifyListeners("liveVideoStopped", data: [:])
      }
        
    }

    @objc private func switchCamera() {
        nodePublisher?.switchCamera()
    }

    @objc private func toggleMinimize() {
        guard let preview = self.previewView else { return }
        guard let vc = self.bridge?.viewController else { return }
        guard let cameraVw = self.cameraView else { return }
      
        if !isMinimized {
            stopButton?.isHidden = true
            switchCameraButton?.isHidden = true
            minimizeButton?.setImage(UIImage(named: "ZoomIcon"), for: .normal)

            let smallFrame = CGRect(x: vc.view.frame.width - 120, y: vc.view.frame.height - 180, width: 100, height: 150)
            preview.frame = smallFrame
            cameraVw.frame = preview.bounds
        } else {
            stopButton?.isHidden = false
            switchCameraButton?.isHidden = false
            minimizeButton?.setImage(UIImage(named: "MinimizeIcon"), for: .normal)

            preview.frame = originalFrame
        }

        isMinimized.toggle()
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let view = gesture.view, isMinimized else { return }

        let translation = gesture.translation(in: view.superview)
        view.center = CGPoint(x: view.center.x + translation.x, y: view.center.y + translation.y)
        gesture.setTranslation(.zero, in: view.superview)
    }
  
  @objc func handleAudioSessionInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else { return }
        switch type {
        case .began:
            print("🔇 Audio interrupted")
            stop()
        case .ended:
            print("🔊 Audio interruption ended")
        @unknown default:
            break
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

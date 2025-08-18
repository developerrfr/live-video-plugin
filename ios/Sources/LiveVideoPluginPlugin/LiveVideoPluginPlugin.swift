import Foundation
import AVFoundation
import AVFAudio
import Capacitor
import HaishinKit
import VideoToolbox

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

  var switchCameraButton: UIButton?
  var stopButton: UIButton?
  var minimizeButton: UIButton?
  var liveBtn: UIButton?
  var previewView = UIView()
  var cameraView: UIView?
  var playerLayer: AVCaptureVideoPreviewLayer!
  var isMinimized = false
  private var originalFrame: CGRect = .zero
  private var miniFrame: CGRect = .zero
  private var view: UIView!
  private var miniSize = CGSize(width: 128, height: 172)
  
  private let rtmpConnection = RTMPConnection()
  private lazy var rtmpStream = RTMPStream(connection: rtmpConnection)
  private var rtmpURL = ""
  private var streamName = ""
  var usingBackCamera: Bool = true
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
    
    if let url = URL(string: streamLink) {
        let parts = url.pathComponents.filter { $0 != "/" } // ["live", "xxxx"]
        if parts.count >= 2 {
          let baseURL = "\(url.scheme ?? "rtmp")://\(url.host ?? "")/\(parts[0])"
          let streamKey = parts[1]
          self.rtmpURL = baseURL
          self.streamName = streamKey
        }
    }
    
    guard let vc = self.bridge?.viewController else {
      call.reject("No view controller")
      return
    }
    
    view = vc.view
    originalFrame = view.frame
    DispatchQueue.main.async {
      self.configureStream()
      self.setupCameraView()
      self.startPublish()
      self.setupGestures()
      call.resolve()
    }
  }
  
  private func setupCameraView() {
   
    miniFrame = CGRect(
      x: view.bounds.width - miniSize.width - 16,
      y: view.bounds.height - miniSize.height - 100,
      width: miniSize.width,
      height: miniSize.height
    )
    let switchBtn = UIButton(type: .custom)
    switchBtn.frame = CGRect(x: view.bounds.width - 72, y: view.bounds.height - 72, width: 48, height: 48)
    switchBtn.setImage(UIImage(named: "CameraSwitch"), for: .normal)
    switchBtn.tintColor = .white
    switchBtn.addTarget(self, action: #selector(self.switchCamera), for: .touchUpInside)
    switchCameraButton = switchBtn
    view.addSubview(switchBtn)
    
    // Stop Button
    let stopBtn = UIButton(type: .custom)
    stopBtn.frame = CGRect(x: (view.bounds.width - 56) / 2, y: view.bounds.height - 72, width: 56, height: 56)
    stopBtn.setImage(UIImage(named: "StopIcon"), for: .normal)
    stopBtn.tintColor = .white
    stopBtn.addTarget(self, action: #selector(self.stop), for: .touchUpInside)
    view.addSubview(stopBtn)
    self.stopButton = stopBtn
    
    // Minimize Button
    let minBtn = UIButton(type: .custom)
    minBtn.frame = CGRect(x: 24, y: view.bounds.height - 72, width: 48, height: 48)
    minBtn.setImage(UIImage(named: "MinimizeIcon"), for: .normal)
    minBtn.tintColor = .white
    minBtn.addTarget(self, action: #selector(self.handleTap), for: .touchUpInside)
    view.addSubview(minBtn)
    self.minimizeButton = minBtn
    
    // Live indicator (optional)
    liveBtn = UIButton(type: .custom)
    liveBtn!.frame = CGRect(x: view.bounds.width - 72, y: 24, width: 56, height: 56)
    liveBtn!.setImage(UIImage(named: "LiveIcon"), for: .normal)
    liveBtn!.tintColor = .red
    view.addSubview(liveBtn!)
  }
  
  @objc private func switchCamera() {
  }
  
  private func configureStream() {
      // Capture session controls
    rtmpStream.frameRate = 30
    rtmpStream.sessionPreset = AVCaptureSession.Preset.hd1280x720
    /// Specifies the video capture settings.
    rtmpStream.videoCapture(for: 0)?.isVideoMirrored = false
    rtmpStream.videoCapture(for: 0)?.preferredVideoStabilizationMode = .auto
    // rtmpStream.videoCapture(for: 1).isVideoMirrored = false

    // Specifies the audio codec settings.
    rtmpStream.audioSettings = AudioCodecSettings(
      bitRate: 64 * 1000
    )

    // Specifies the video codec settings.
    rtmpStream.videoSettings = VideoCodecSettings(
      videoSize: .init(width: 720, height: 1280),
      profileLevel: kVTProfileLevel_H264_Baseline_3_1 as String,
      bitRate: 640 * 1000,
      maxKeyFrameIntervalDuration: 2,
      scalingMode: .trim,
      bitRateMode: .average,
      allowFrameReordering: nil,
      isHardwareEncoderEnabled: true
    )
    
    rtmpStream.attachCamera(
      AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: usingBackCamera ? .back : .front)
    ) { error in
    }
    rtmpStream.attachAudio(AVCaptureDevice.default(for: .audio)) { error in
        
    }
    previewView.frame = view.bounds
    view.addSubview(previewView)
    playerLayer = AVCaptureVideoPreviewLayer(session: rtmpStream.mixer.session)
    playerLayer.videoGravity = .resizeAspectFill
    playerLayer.frame = view.bounds
    previewView.layer.addSublayer(playerLayer)
  }

  private func startPublish() {
      // Activate audio for background continuity if needed
      rtmpConnection.connect(rtmpURL) // e.g., rtmp://x.x.x.x/live
      rtmpStream.publish(streamName)  // e.g., streamKey
  }

  private func stopPublish() {
      rtmpStream.close()
      rtmpConnection.close()
      rtmpStream.mixer.session.stopRunning()
      rtmpStream.attachCamera(nil)
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }
  
  @objc public func stopStream(_ call: CAPPluginCall) {
    DispatchQueue.main.async {
      self.stop()
      call.resolve()
    }
  }
  
  @objc private func stop() {
    previewView.removeFromSuperview()
    stopButton?.removeFromSuperview()
    switchCameraButton?.removeFromSuperview()
    liveBtn?.removeFromSuperview()
    stopPublish()
    notifyListeners("liveVideoStopped", data: [:])
    playerLayer?.removeFromSuperlayer()
  }
  
  private func setupGestures() {
    let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan2(_:)))
    self.previewView.addGestureRecognizer(pan)
    
    let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
    previewView.addGestureRecognizer(tap)
  }
  
  @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
      if isMinimized {
          maximize()
      }
  }
  @objc private func handlePan2(_ gesture: UIPanGestureRecognizer) {
    guard let vc = self.bridge?.viewController else {
      return
    }
    let translation = gesture.translation(in: vc.view)
    switch gesture.state {
    case .changed:
      if isMinimized {
        // Drag mini view
        previewView.center = CGPoint(
          x: (previewView.center.x ?? 0) + translation.x,
          y: (previewView.center.y ?? 0) + translation.y
        )
        gesture.setTranslation(.zero, in: vc.view)
      } else {
        // Move down from full screen
        previewView.frame.origin.y = max(0, previewView.frame.origin.y + translation.y)
        gesture.setTranslation(.zero, in: vc.view)
      }
    case .ended:
      if !isMinimized {
        if previewView.frame.origin.y > vc.view.bounds.height / 4 {
          minimize()
        } else {
          maximize()
        }
      }else {
        // Snap to nearest corner
        snapToNearestCorner()
    }
    default:
      break
    }
  }
  
  private func minimize() {
      let bottomRight = CGRect(
          x: view.bounds.width - miniSize.width - 16,
          y: view.bounds.height - miniSize.height - 100,
          width: miniSize.width,
          height: miniSize.height
      )

      UIView.animate(withDuration: 0.3, animations: {
          self.previewView.frame = bottomRight
          self.playerLayer.frame = self.previewView.bounds
          self.previewView.layer.borderWidth = 2
          self.previewView.layer.borderColor = UIColor.white.cgColor
          self.previewView.layer.cornerRadius = 8
          self.previewView.clipsToBounds = true
      }, completion: { _ in
          self.isMinimized = true
      })
    
    showhideMiniView(isHidden: true)
    
  }
  
  private func showhideMiniView(isHidden: Bool) {
    minimizeButton?.isHidden = isHidden
    liveBtn?.isHidden = isHidden
    stopButton?.isHidden = isHidden
    switchCameraButton?.isHidden = isHidden
  }

  private func maximize() {
      UIView.animate(withDuration: 0.3, animations: {
          self.previewView.frame = self.originalFrame
          self.playerLayer.frame = self.previewView.bounds
          // Remove border
          self.previewView.layer.borderWidth = 0
          self.previewView.layer.borderColor = nil
          self.previewView.layer.cornerRadius = 0
      }, completion: { _ in
          self.isMinimized = false
      })
    
    showhideMiniView(isHidden: false)
  }
  
  private func snapToNearestCorner() {
    let safeX: CGFloat = 16
    let safeY: CGFloat = 80 // avoid status bar / notch
    
    // Possible corners
    let topLeft = CGPoint(x: safeX + miniSize.width / 2, y: safeY + miniSize.height / 2)
    let topRight = CGPoint(x: view.bounds.width - safeX - miniSize.width / 2, y: safeY + miniSize.height / 2)
    let bottomLeft = CGPoint(x: safeX + miniSize.width / 2, y: view.bounds.height - safeY - miniSize.height / 2)
    let bottomRight = CGPoint(x: view.bounds.width - safeX - miniSize.width / 2, y: view.bounds.height - safeY - miniSize.height / 2)
    
    let corners = [topLeft, topRight, bottomLeft, bottomRight]
    
    // Find nearest corner
    let currentCenter = previewView.center
    let nearest = corners.min(by: { dist($0, currentCenter) < dist($1, currentCenter) })!
    
    // Animate snap
    UIView.animate(withDuration: 0.25, delay: 0, options: [.curveEaseOut], animations: {
      self.previewView.center = nearest
    }, completion: nil)
  }
  
  private func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    return sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2))
  }
}

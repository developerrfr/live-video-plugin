import Foundation
import AVFoundation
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
  /*
   var nodePublisher: NodePublisher?
   var previewView: UIView?
   var stopButton: UIButton?
   var switchCameraButton: UIButton?
   var minimizeButton: UIButton?
   var originalFrame: CGRect = .zero
   var isMinimized = false
   var cameraView: UIView?
   private var miniFrame: CGRect = .zero
   */
  var nodePublisher: NodePublisher?
  var switchCameraButton: UIButton?
  var stopButton: UIButton?
  var previewView = UIView()
  var playerLayer: AVCaptureVideoPreviewLayer!
  var isMinimized = false
  private var originalFrame: CGRect = .zero
  private var miniFrame: CGRect = .zero
  private var view: UIView!
  private var miniSize = CGSize(width: 128, height: 172)
  
  private func setupCameraView() {
    previewView.frame = view.bounds
    view.addSubview(previewView)
    originalFrame = previewView.frame
    
    // Define mini frame: bottom right corner
    //let miniWidth: CGFloat = 128
    //let miniHeight: CGFloat = 172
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
  }
  
  @objc private func switchCamera() {
    // nodePublisher?.switchCamera()
  }
  
  private func setupCamera() {
    let session = AVCaptureSession()
    session.sessionPreset = .high
    
    if let camera = AVCaptureDevice.default(for: .video),
       let input = try? AVCaptureDeviceInput(device: camera),
       session.canAddInput(input) {
      session.addInput(input)
    }
    
    playerLayer = AVCaptureVideoPreviewLayer(session: session)
    playerLayer.videoGravity = .resizeAspectFill
    playerLayer.frame = previewView.bounds
    previewView.layer.addSublayer(playerLayer)
    
    session.startRunning()
  }
  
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
    
    guard let vc = self.bridge?.viewController else {
      call.reject("No view controller")
      return
    }
    
    view = vc.view
    DispatchQueue.main.async {
      // self.stop()
      self.setupCameraView()
      self.setupCamera()
      self.setupGestures()
      
      let publisher = NodePublisher()
      publisher.attach(self.previewView)
      publisher.setAudioParamWithCodec(Int32(NMC_CODEC_ID_AAC), profile: Int32(NMC_PROFILE_AUTO), samplerate: 48000, channels: 1, bitrate: 64000)
      publisher.videoOrientation = UInt(VIDEO_ORIENTATION_PORTRAIT)
      publisher.setVideoParamWithCodec(Int32(NMC_CODEC_ID_H264), profile: Int32(NMC_PROFILE_AUTO), width: 720, height: 1280, fps: 30, bitrate: 2_000_000)
      publisher.openCamera(false)
      publisher.start(streamLink)
      
      
      self.nodePublisher = publisher
      call.resolve()
    }
    
    /*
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
     minBtn.addTarget(self, action: #selector(self.handleTap), for: .touchUpInside)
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
     
     Touch drag support
     let panGesture = UIPanGestureRecognizer(target: self, action: #selector(self.handlePan(_:)))
     preview.addGestureRecognizer(panGesture)
     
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
     */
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
    }
    notifyListeners("liveVideoStopped", data: [:])
    previewView.removeFromSuperview()
    stopButton?.removeFromSuperview()
    switchCameraButton?.removeFromSuperview()
    
  }
  /*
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
   cameraVw.frame = smallFrame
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
   */
  private func setupGestures() {
    let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan2(_:)))
    self.previewView.addGestureRecognizer(pan)
    
    let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap))
    previewView.addGestureRecognizer(tap)
  }
  
  @objc private func handleTap() {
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
    switchCameraButton?.isHidden = true
    stopButton?.isHidden = true
    UIView.animate(withDuration: 0.3, animations: {
      self.previewView.frame = self.miniFrame
      self.playerLayer.frame = self.previewView.bounds
    }, completion: { _ in
      self.isMinimized = true
    })
  }
  
  private func maximize() {
    switchCameraButton?.isHidden = false
    stopButton?.isHidden = false
    UIView.animate(withDuration: 0.3, animations: {
      self.previewView.frame = self.originalFrame
      self.playerLayer.frame = self.previewView.bounds
    }, completion: { _ in
      self.isMinimized = false
    })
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

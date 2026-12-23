Pod::Spec.new do |s|
  s.name             = 'ecochain_rtc'
  s.version          = '0.1.0'
  s.summary          = 'Ecochain RTC SDK'
  s.description      = 'Records a meeting to a file on this Mac.'
  s.homepage         = 'https://ecochain.uz'
  s.license          = { :type => 'Proprietary' }
  s.author           = 'Ecochain'
  s.source           = { :path => '.' }
  s.source_files = 'ecochain_rtc/Sources/ecochain_rtc/**/*'
  s.dependency 'FlutterMacOS'
  s.dependency 'flutter_webrtc'
  s.dependency 'WebRTC-SDK'
  s.weak_frameworks = 'ScreenCaptureKit'
  s.platform = :osx, '10.15'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end

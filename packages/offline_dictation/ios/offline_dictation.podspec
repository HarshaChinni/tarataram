Pod::Spec.new do |s|
  s.name = 'offline_dictation'
  s.version = '0.1.0'
  s.summary = 'On-device speech recognition for tarataram.'
  s.homepage = 'https://flutter.dev'
  s.author = 'tarataram'
  s.source = { :path => '.' }
  s.source_files = 'offline_dictation/Sources/offline_dictation/**/*.swift'
  s.resource_bundles = { 'offline_dictation_privacy' => ['offline_dictation/Sources/offline_dictation/PrivacyInfo.xcprivacy'] }
  s.dependency 'Flutter'
  s.platform = :ios, '17.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
  s.swift_version = '5.0'
end

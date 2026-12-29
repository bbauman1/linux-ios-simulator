Pod::Spec.new do |s|
  s.name = 'LocalPod'; s.version = '1.0.0'; s.summary = 'Fixture'; s.homepage = 'https://example.com'
  s.license = 'MIT'; s.author = 'Fixture'; s.source = { :path => '.' }
  s.ios.deployment_target = '17.0'; s.swift_version = '5.0'
  s.default_subspec = 'Core'
  s.subspec 'Core' do |c|
    c.source_files = 'Sources/**/*.swift', 'CSources/*.{h,c}'
    c.public_header_files = 'CSources/*.h'
    c.resource_bundles = { 'LocalPodAssets' => ['Assets/*.json'] }
  end
  s.subspec 'Extra' do |c|
    c.source_files = 'Extra/*.swift'; c.dependency 'LocalPod/Core'
    c.pod_target_xcconfig = { 'SWIFT_ACTIVE_COMPILATION_CONDITIONS' => 'LOCALPOD_EXTRA' }
  end
end

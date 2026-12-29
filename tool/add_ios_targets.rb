#!/usr/bin/env ruby
# Adds the home-screen widget (with the lock-screen Live Activity) and the
# Apple Watch app to ios/Runner.xcodeproj, in place of the steps in Xcode:
#
#   gem install xcodeproj        # comes with CocoaPods
#   ruby tool/add_ios_targets.rb widget watch
#
# They are not in the committed project because each needs an identifier and
# a provisioning profile on the Apple account (docs/IOS_WIDGET.md,
# docs/WATCH.md): with them in, a release without those could not be signed.
# CI adds both and builds them unsigned; release.yml adds those whose
# profile is among the secrets, and passes their names and the team in
# LUMIFX_TEAM_ID, LUMIFX_WIDGET_PROFILE and LUMIFX_WATCH_PROFILE. Running it
# again changes nothing.
require 'xcodeproj'

ROOT = File.expand_path('../ios', __dir__)
APP_ID = 'com.lumifx.lumifx'

wanted = ARGV.empty? ? %w[widget watch] : ARGV
unknown = wanted - %w[widget watch]
abort "Unknown: #{unknown.join(', ')} (widget, watch)" unless unknown.empty?

project = Xcodeproj::Project.open(File.join(ROOT, 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' }

# FLUTTER_BUILD_NAME and FLUTTER_BUILD_NUMBER; not Release.xcconfig, which
# holds the app's own signing in a release.
flutter = project.main_group['Flutter']
VERSIONS = flutter.files.find { |f| f.path.end_with?('Generated.xcconfig') } ||
           flutter.new_file('Flutter/Generated.xcconfig')

def add_files(project, target, folder)
  group = project.main_group.new_group(folder, folder)
  Dir.children(File.join(ROOT, folder)).sort.each do |name|
    file = group.new_file(name)
    case File.extname(name)
    when '.swift' then target.source_build_phase.add_file_reference(file)
    when '.xcassets', '.xcstrings', '.xcprivacy' then target.resources_build_phase.add_file_reference(file)
    end
  end
end

def signing(profile)
  return { 'CODE_SIGN_STYLE' => 'Automatic' } if profile.to_s.empty?

  {
    'CODE_SIGN_STYLE' => 'Manual',
    'CODE_SIGN_IDENTITY' => 'Apple Distribution',
    'DEVELOPMENT_TEAM' => ENV.fetch('LUMIFX_TEAM_ID'),
    'PROVISIONING_PROFILE_SPECIFIER' => profile,
  }
end

def configure(target, profile, settings)
  target.build_configurations.each do |configuration|
    configuration.base_configuration_reference = VERSIONS
    configuration.build_settings.delete('ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME')
    configuration.build_settings.merge!(
      {
        'CURRENT_PROJECT_VERSION' => '$(FLUTTER_BUILD_NUMBER)',
        'GENERATE_INFOPLIST_FILE' => 'YES',
        'INFOPLIST_KEY_CFBundleDisplayName' => 'LumiFX',
        'MARKETING_VERSION' => '$(FLUTTER_BUILD_NAME)',
        'PRODUCT_NAME' => '$(TARGET_NAME)',
        'SKIP_INSTALL' => 'YES',
        'SWIFT_VERSION' => '5.0',
      },
    )
    configuration.build_settings.merge!(signing(profile)).merge!(settings)
  end
end

# Copied into the app before "Thin Binary", which reads the whole app: after
# it, Xcode finds a cycle.
def embed(project, runner, target, name, destination, path)
  phase = project.new(Xcodeproj::Project::Object::PBXCopyFilesBuildPhase)
  phase.name = name
  phase.symbol_dst_subfolder_spec = destination
  phase.dst_path = path
  file = phase.add_file_reference(target.product_reference)
  file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }
  thin = runner.build_phases.index { |p| p.display_name == 'Thin Binary' }
  runner.build_phases.insert(thin, phase)
  runner.add_dependency(target)
end

exists = ->(name) { project.targets.any? { |t| t.name == name } }

if wanted.include?('widget') && !exists.call('LumiFXWidget')
  widget = project.new_target(:app_extension, 'LumiFXWidget', :ios, '15.0', nil, :swift)
  add_files(project, widget, 'LumiFXWidget')
  configure(widget, ENV['LUMIFX_WIDGET_PROFILE'], {
    'APPLICATION_EXTENSION_API_ONLY' => 'YES',
    'CODE_SIGN_ENTITLEMENTS' => 'LumiFXWidget/LumiFXWidget.entitlements',
    'INFOPLIST_FILE' => 'LumiFXWidget/Info.plist',
    'LD_RUNPATH_SEARCH_PATHS' =>
      '$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks',
    'PRODUCT_BUNDLE_IDENTIFIER' => "#{APP_ID}.LumiFXWidget",
    'TARGETED_DEVICE_FAMILY' => '1,2',
  })
  embed(project, runner, widget, 'Embed Foundation Extensions', :plug_ins, '')
  # The favourites reach the widget through the App Group.
  runner.build_configurations.each do |configuration|
    configuration.build_settings['CODE_SIGN_ENTITLEMENTS'] = 'Runner/Runner.entitlements'
  end
  puts 'Added LumiFXWidget'
end

if wanted.include?('watch') && !exists.call('LumiFXWatch')
  watch = project.new_target(:application, 'LumiFXWatch', :watchos, '9.0', nil, :swift)
  add_files(project, watch, 'LumiFXWatch')
  configure(watch, ENV['LUMIFX_WATCH_PROFILE'], {
    'ASSETCATALOG_COMPILER_APPICON_NAME' => 'AppIcon',
    'INFOPLIST_KEY_WKCompanionAppBundleIdentifier' => APP_ID,
    'INFOPLIST_KEY_WKRunsIndependentlyOfCompanionApp' => 'NO',
    'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/Frameworks',
    'PRODUCT_BUNDLE_IDENTIFIER' => "#{APP_ID}.watchkitapp",
    'SDKROOT' => 'watchos',
    # The project says iphoneos, for every target.
    'SUPPORTED_PLATFORMS' => 'watchos watchsimulator',
    'TARGETED_DEVICE_FAMILY' => '4',
  })
  embed(project, runner, watch, 'Embed Watch Content', :products_directory,
        '$(CONTENTS_FOLDER_PATH)/Watch')
  puts 'Added LumiFXWatch'
end

# Swift links Foundation by itself; the gem's references name one version of
# the SDK, which the next Xcode does not have.
project.targets.each do |target|
  next unless %w[LumiFXWidget LumiFXWatch].include?(target.name)

  target.frameworks_build_phase.clear
end
project.main_group['Frameworks']&.recursive_children&.each do |child|
  child.remove_from_project if child.isa == 'PBXFileReference' && child.path.end_with?('/Foundation.framework')
end
%w[Frameworks/iOS Frameworks/watchOS Frameworks].each do |path|
  group = project.main_group[path]
  group.remove_from_project if group && group.children.empty?
end

project.save

set(VPP_NAME "${CMAKE_PROJECT_NAME}" CACHE PATH "The name of the project")
set(VPP_COMPANY "MyCompany" CACHE PATH "The name of the company")
set(VPP_URL "www.vamp-plugins.org" CACHE PATH "The URL of the project")
set(VPP_APPID "00000000-0000-0000-0000-000000000000" CACHE PATH "The unique ID of the project for the Windows installer")
set(VPP_BUILD_TAG "${CMAKE_PROJECT_VERSION}" CACHE STRING "The current tag of the project")
set(VPP_ABOUT_FILE "" CACHE PATH "The about file to add to the distribution")
set(VPP_CHANGELOG_FILE "" CACHE PATH "The changelog file to add to the distribution")
set(VPP_ICON_FILE "${CMAKE_CURRENT_LIST_DIR}/ircam-logo-noir-rs.png" CACHE PATH "The icon file to add to the distribution")
set(VPP_ICON_DARK_FILE "${CMAKE_CURRENT_LIST_DIR}/ircam-logo-blanc-rs.png" CACHE PATH "The icon file to add to the distribution in dark mode (macOS)")
set(VPP_WIZARD_IMAGE_FILE "${CMAKE_CURRENT_LIST_DIR}/ircam-logo-noir-rs.bmp" CACHE PATH "The image file of the welcome and finish pages of the installer (Windows)")
set(VPP_WIZARD_SMALL_IMAGE_FILE "${CMAKE_CURRENT_LIST_DIR}/ircam-logo-small.bmp" CACHE PATH "The image file of the other pages of the installer (Windows)")
set(VPP_DIR ${CMAKE_CURRENT_BINARY_DIR}/Package CACHE PATH "The installation directory of the package")

set(VPP_CODESIGN_WINDOWS_KEYFILE "" CACHE PATH "The Windows (.pfx) certificate file")
set(VPP_CODESIGN_WINDOWS_KEYPASSWORD "" CACHE STRING "The password of the Windows (.pfx) certificate file")
set(VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT "Developer ID Application" CACHE STRING "The Apple Developer ID Application certificate")
set(VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT "Developer ID Installer" CACHE STRING "The Apple Developer ID Installer certificate")
set(VPP_CODESIGN_APPLE_KEYCHAIN_PROFILE_INSTALLER "notary-installer" CACHE STRING "The Apple keychain profile for installer")
set(VPP_CODESIGN_APPLE_ENTITLEMENTS "${CMAKE_CURRENT_LIST_DIR}/vamp-plugins.entitlements")

option(VPP_NOTARIZE OFF)

# Check if the notarization can be performed
if(WIN32 AND VPP_NOTARIZE)
  if(EXISTS ${VPP_CODESIGN_WINDOWS_KEYFILE})
    message(STATUS "Windows notarization with ${VPP_CODESIGN_WINDOWS_KEYFILE} certificate is available")
    set(VPP_NOTARIZE ON)
  elseif(NOT VPP_CODESIGN_WINDOWS_KEYFILE STREQUAL "")
    message(WARNING "Windows notarization with ${VPP_CODESIGN_WINDOWS_KEYFILE} certificate is not available")
    set(VPP_NOTARIZE OFF)
  else()
    set(VPP_NOTARIZE OFF)
  endif()
elseif(APPLE AND VPP_NOTARIZE)
  execute_process(COMMAND security find-certificate -c ${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT} OUTPUT_VARIABLE CERTIFICATE_RESULT ERROR_VARIABLE CERTIFICATE_ERROR)
  if(CERTIFICATE_RESULT)
    message(STATUS "Apple notarization with ${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT} certificate is available")
    set(VPP_NOTARIZE ON)
  else()
    message(WARNING "Apple notarization with ${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT} certificate is not available")
    set(VPP_NOTARIZE OFF)
  endif()
  execute_process(COMMAND security find-certificate -c ${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT} OUTPUT_VARIABLE CERTIFICATE_RESULT ERROR_VARIABLE CERTIFICATE_ERROR)
  if(CERTIFICATE_RESULT)
    message(STATUS "Apple notarization with ${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT} certificate is available")
    set(VPP_NOTARIZE ON)
  else(VPP_NOTARIZE)
    message(WARNING "Apple notarization with ${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT} certificate is not available")
    set(VPP_NOTARIZE OFF)
  endif()
endif()

# Prepares the target as a Vamp bundle with the given output name and category file.
# The optional copyright is used to generate the Info.plist file of a macOS bundle.
# On Windows and Linux, the dynamic library is generated directly in the Contents
# directory of the bundle so that it is not created next to it (the output directory
# is created before linking). On macOS, the binary of a bundle has no extension, hence
# a symlink to the library is generated next to it so that the hosts and the vamp plugin
# tester that browse the Vamp path can discover the plugin.
# The bundle is generated in the directory of the build type (Debug or Release) on
# all the OS, hence the Contents directory of the Vamp bundle is the generator
# expression "$<TARGET_FILE_DIR:target>/.." and the resources can be copied in the
# bundle with a single command for all the OS.
function(vpp_prepare_vamp_bundle target outputname catfile copyright)
  set_target_properties(${target} PROPERTIES
    BUNDLE TRUE
    OUTPUT_NAME "${outputname}"
    PREFIX ""
    BUNDLE_EXTENSION "vamp"
  )

  if(APPLE)
    set_target_properties(${target} PROPERTIES
      LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}"
      LIBRARY_OUTPUT_DIRECTORY_DEBUG "${CMAKE_CURRENT_BINARY_DIR}/Debug"
      LIBRARY_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_BINARY_DIR}/Release"
    )

    set_source_files_properties("${catfile}" PROPERTIES MACOSX_PACKAGE_LOCATION "Resources")
    target_sources(${target} PRIVATE "${catfile}")

    # The Info.plist file of the bundle is generated from the output name and the copyright.
    set(VPP_INFO_PLIST_FILE "${CMAKE_CURRENT_BINARY_DIR}/${outputname}-Info.plist")
    file(WRITE ${VPP_INFO_PLIST_FILE} "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "<!DOCTYPE plist PUBLIC \"-//Apple//DTD PLIST 1.0//EN\" \"http://www.apple.com/DTDs/PropertyList-1.0.dtd\">\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "<plist version=\"1.0\">\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "  <dict>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <key>CFBundleExecutable</key>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <string>${outputname}</string>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <key>CFBundlePackageType</key>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <string>iLaX</string>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <key>CFBundleIconFile</key>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <string></string>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <key>CFBundleVersion</key>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <string></string>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <key>CFBundleShortVersionString</key>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "    <string></string>\n")
    if(copyright)
      file(APPEND ${VPP_INFO_PLIST_FILE} "    <key>NSHumanReadableCopyright</key>\n")
      file(APPEND ${VPP_INFO_PLIST_FILE} "    <string>${copyright}</string>\n")
    endif()
    file(APPEND ${VPP_INFO_PLIST_FILE} "  </dict>\n")
    file(APPEND ${VPP_INFO_PLIST_FILE} "</plist>\n")
    set_target_properties(${target} PROPERTIES MACOSX_BUNDLE_INFO_PLIST "${VPP_INFO_PLIST_FILE}")

    add_custom_command(TARGET ${target} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E echo "BNDL????" > "$<TARGET_BUNDLE_CONTENT_DIR:${target}>/PkgInfo"
      COMMAND ${CMAKE_COMMAND} -E create_symlink ${outputname} "$<TARGET_FILE_DIR:${target}>/${outputname}.dylib"
    )
  else()
    if(WIN32)
      set(VPP_BUNDLE_ARCH_DIR "x86_64-win")
    else()
      set(VPP_BUNDLE_ARCH_DIR "x86_64-linux")
    endif()

    set_target_properties(${target} PROPERTIES
      LIBRARY_OUTPUT_DIRECTORY "${CMAKE_CURRENT_BINARY_DIR}/${outputname}.vamp/Contents/${VPP_BUNDLE_ARCH_DIR}"
      LIBRARY_OUTPUT_DIRECTORY_DEBUG "${CMAKE_CURRENT_BINARY_DIR}/Debug/${outputname}.vamp/Contents/${VPP_BUNDLE_ARCH_DIR}"
      LIBRARY_OUTPUT_DIRECTORY_RELEASE "${CMAKE_CURRENT_BINARY_DIR}/Release/${outputname}.vamp/Contents/${VPP_BUNDLE_ARCH_DIR}"
    )

    add_custom_command(TARGET ${target} POST_BUILD
      COMMAND ${CMAKE_COMMAND} -E make_directory "$<TARGET_FILE_DIR:${target}>/../Resources"
      COMMAND ${CMAKE_COMMAND} -E copy "${catfile}" "$<TARGET_FILE_DIR:${target}>/../Resources"
    )
  endif()
endfunction(vpp_prepare_vamp_bundle)

# Adds a plugin to the package and generates the Vamp bundle.
# OUTPUT_NAME is the required output name of the dynamic library of the plugin.
# CATFILE is the required category file of the plugin.
# COPYRIGHT is an optional copyright used to generate the Info.plist file of a macOS bundle.
# VERSION is an optional version of the plugin that defines the PLUGIN_VERSION macro
# for the compilation of the sources of the target.
# INSTALL enables (ON or OFF) the install rules for the plugin.
# DEBUG enables (ON or OFF) the debugging of the plugin with the Partiels application
# and requires DEBUG_DOCUMENT that is the document used by the Partiels application.
# TESTER enables (ON or OFF) the ctest with the vamp plugin tester.
# TESTER_ARGUMENTS are the arguments of the command line of the vamp plugin tester.
# TESTER_TIMEOUT is the timeout in seconds of the test with the vamp plugin tester
# (no timeout when it is omitted or when the value is zero).
# The Contents directory of the generated Vamp bundle is the generator expression
# "$<TARGET_FILE_DIR:target>/.." on all the OS, hence the resources can be copied
# in the bundle with a single command for all the OS.
function(vpp_add_plugin target)
  cmake_parse_arguments(VPP_PLUGIN
    ""
    "OUTPUT_NAME;CATFILE;COPYRIGHT;VERSION;DEBUG_DOCUMENT;TESTER_TIMEOUT;INSTALL;DEBUG;TESTER"
    "TESTER_ARGUMENTS"
    ${ARGN})

  if(VPP_PLUGIN_UNPARSED_ARGUMENTS)
    message(WARNING "vpp_add_plugin: unknown arguments ${VPP_PLUGIN_UNPARSED_ARGUMENTS}")
  endif()
  if(NOT VPP_PLUGIN_OUTPUT_NAME)
    message(FATAL_ERROR "vpp_add_plugin: the keyword OUTPUT_NAME is required")
  endif()
  if(NOT VPP_PLUGIN_CATFILE)
    message(FATAL_ERROR "vpp_add_plugin: the keyword CATFILE is required")
  endif()
  if(VPP_PLUGIN_DEBUG AND NOT VPP_PLUGIN_DEBUG_DOCUMENT)
    message(FATAL_ERROR "vpp_add_plugin: the keyword DEBUG_DOCUMENT is required when DEBUG is enabled")
  endif()

  vpp_add_plugin_imp(${target} "${VPP_PLUGIN_OUTPUT_NAME}" "${VPP_PLUGIN_CATFILE}" "${VPP_PLUGIN_COPYRIGHT}")

  if(VPP_PLUGIN_VERSION)
    target_compile_definitions(${target} PRIVATE PLUGIN_VERSION=${VPP_PLUGIN_VERSION})
  endif()

  if(VPP_PLUGIN_INSTALL)
    vpp_set_plugin_install(${target})
  endif()

  if(VPP_PLUGIN_DEBUG)
    vpp_set_plugin_debug(${target} "${VPP_PLUGIN_DEBUG_DOCUMENT}")
  endif()

  if(VPP_PLUGIN_TESTER)
    if(VPP_PLUGIN_TESTER_TIMEOUT)
      vpp_enable_vamp_plugin_tester(${target} ${VPP_PLUGIN_TESTER_ARGUMENTS} TIMEOUT ${VPP_PLUGIN_TESTER_TIMEOUT})
    else()
      vpp_enable_vamp_plugin_tester(${target} ${VPP_PLUGIN_TESTER_ARGUMENTS})
    endif()
  endif()
endfunction(vpp_add_plugin)

# Generations
if(WIN32) # WINDOWS

  set(VPP_PACKAGE "${VPP_DIR}/${VPP_NAME}-Windows.exe")

  set(VPP_TEMP_DIR "${CMAKE_CURRENT_BINARY_DIR}/PkgTemp")
  cmake_path(NATIVE_PATH VPP_TEMP_DIR VPP_TEMP_DIR_NAT)
  set(VPP_ISS_FILE "${VPP_TEMP_DIR}/package.iss")
  set(VPP_SCRIPT "${VPP_TEMP_DIR}/package.bat")

  file(WRITE ${VPP_ISS_FILE} "#define MyAppName \"${VPP_NAME}\"\n")
  file(APPEND ${VPP_ISS_FILE} "\n")
  file(APPEND ${VPP_ISS_FILE} "[Setup]\n")
  file(APPEND ${VPP_ISS_FILE} "AppId={{${VPP_APPID}}}\n")
  file(APPEND ${VPP_ISS_FILE} "AppName=\"${VPP_NAME}\"\n")
  file(APPEND ${VPP_ISS_FILE} "AppVerName={#MyAppVerName}\n")
  file(APPEND ${VPP_ISS_FILE} "AppPublisher=\"${VPP_COMPANY}\"\n")
  file(APPEND ${VPP_ISS_FILE} "AppPublisherURL=\"${VPP_URL}\"\n")
  file(APPEND ${VPP_ISS_FILE} "AppSupportURL=\"${VPP_URL}\"\n")
  file(APPEND ${VPP_ISS_FILE} "AppUpdatesURL=\"${VPP_URL}\"\n")
  file(APPEND ${VPP_ISS_FILE} "DefaultDirName=\"{commonpf64}\\Vamp Plugins\"\n")
  file(APPEND ${VPP_ISS_FILE} "DisableProgramGroupPage=yes\n")
  file(APPEND ${VPP_ISS_FILE} "DisableDirPage=no\n")
  file(APPEND ${VPP_ISS_FILE} "OutputDir=..\\build\n")
  file(APPEND ${VPP_ISS_FILE} "InfoBeforeFile=${VPP_ABOUT_FILE}\n")
  file(APPEND ${VPP_ISS_FILE} "OutputBaseFilename=${VPP_NAME}-Windows\n")
  file(APPEND ${VPP_ISS_FILE} "Compression=lzma\n")
  file(APPEND ${VPP_ISS_FILE} "SolidCompression=yes\n")
  file(APPEND ${VPP_ISS_FILE} "WizardStyle=modern\n")
  if(EXISTS "${VPP_WIZARD_IMAGE_FILE}")
    file(APPEND ${VPP_ISS_FILE} "WizardImageFile=${VPP_WIZARD_IMAGE_FILE}\n")
  endif()
  if(EXISTS "${VPP_WIZARD_SMALL_IMAGE_FILE}")
    file(APPEND ${VPP_ISS_FILE} "WizardSmallImageFile=${VPP_WIZARD_SMALL_IMAGE_FILE}\n")
  endif()
  file(APPEND ${VPP_ISS_FILE} "ChangesEnvironment=yes\n")
  file(APPEND ${VPP_ISS_FILE} "Uninstallable=no\n")
  file(APPEND ${VPP_ISS_FILE} "\n")
  file(APPEND ${VPP_ISS_FILE} "[Languages]\n")
  file(APPEND ${VPP_ISS_FILE} "Name: \"english\"; MessagesFile: \"compiler:Default.isl\"\n")
  file(APPEND ${VPP_ISS_FILE} "\n")
  file(APPEND ${VPP_ISS_FILE} "[Files]\n")

  function(vpp_add_file file destination)
    get_filename_component(file_name ${file} NAME)
    get_filename_component(file_name_we ${file} NAME_WE)
    string(REPLACE " " "_" file_name_we ${file_name_we})
    file(APPEND ${VPP_ISS_FILE} " Source: \"${VPP_TEMP_DIR_NAT}\\${file_name}\"; DestDir: \"${destination}\"; Flags: ignoreversion\n")

    add_custom_target(${file_name_we}_package COMMAND ${CMAKE_COMMAND} -E copy ${file} ${VPP_TEMP_DIR})
    add_dependencies(${VPP_NAME}_package ${file_name_we}_package)
  endfunction()
  
  function(vpp_add_plugin_imp target outputname catfile copyright)
    set(PLUGIN_NAME "${outputname}")

    vpp_prepare_vamp_bundle(${target} "${outputname}" "${catfile}" "${copyright}")

    file(MAKE_DIRECTORY ${VPP_TEMP_DIR}/${PLUGIN_NAME}.vamp)

    file(APPEND ${VPP_ISS_FILE} " Source: \"${VPP_TEMP_DIR_NAT}\\${PLUGIN_NAME}.vamp\\*\"; DestDir: \"{app}\\${PLUGIN_NAME}.vamp\"; Flags: ignoreversion recursesubdirs\n")

    # Remove the files that may have been installed by the previous versions of the plugin
    file(APPEND ${VPP_ISS_FILE} "\n[InstallDelete]\n")
    file(APPEND ${VPP_ISS_FILE} "Type: files; Name: \"{app}\\${PLUGIN_NAME}.dll\"\n")
    file(APPEND ${VPP_ISS_FILE} "Type: files; Name: \"{app}\\${PLUGIN_NAME}.cat\"\n")

    # The dynamic library is generated in the Contents directory of the bundle,
    # hence the bundle directory is two levels above the directory of the library.
    add_custom_target(${target}_package
      COMMAND ${CMAKE_COMMAND} -E copy_directory "$<TARGET_FILE_DIR:${target}>/../.." ${VPP_TEMP_DIR}/${PLUGIN_NAME}.vamp
    )

    add_dependencies(${target}_package ${target})
    add_dependencies(${VPP_NAME}_package ${target}_package)
  endfunction(vpp_add_plugin_imp)

  find_program(ISCC_EXE "iscc" HINTS "C:/Program Files (x86)/Inno Setup 6" REQUIRED)
  cmake_path(NATIVE_PATH ISCC_EXE ISCC_EXE_NAT)
  cmake_path(NATIVE_PATH VPP_DIR VPP_DIR_NAT)
  cmake_path(NATIVE_PATH VPP_ISS_FILE VPP_ISS_FILE_NAT)
  file(WRITE ${VPP_SCRIPT} "\"${ISCC_EXE_NAT}\" /DMyAppVerName=\"${VPP_BUILD_TAG}\" /O\"${VPP_DIR_NAT}\" \"${VPP_ISS_FILE_NAT}\"\n")

  if(VPP_NOTARIZE)
    find_program(SIGNTOOL_EXE "signtool" HINTS "C:/Program Files (x86)/Windows Kits/10/bin/10.0.19041.0/x64" REQUIRED)
    cmake_path(NATIVE_PATH SIGNTOOL_EXE SIGNTOOL_EXE_NAT)
    cmake_path(NATIVE_PATH VPP_PACKAGE VPP_PACKAGE_NAT)
    cmake_path(NATIVE_PATH VPP_CODESIGN_WINDOWS_KEYFILE VPP_CODESIGN_WINDOWS_KEYFILE_NAT)
    file(APPEND ${VPP_SCRIPT} "\"${SIGNTOOL_EXE_NAT}\" sign /f \"${VPP_CODESIGN_WINDOWS_KEYFILE_NAT}\" /p \"${VPP_CODESIGN_WINDOWS_KEYPASSWORD}\" /fd SHA256 /td SHA256 /tr http://timestamp.sectigo.com \"${VPP_PACKAGE_NAT}\"\n")
    file(APPEND ${VPP_SCRIPT} "\"${SIGNTOOL_EXE_NAT}\" verify /pa \"${VPP_PACKAGE_NAT}\"\n")
  endif()

  add_custom_target(${VPP_NAME}_package ALL COMMAND ${VPP_SCRIPT} COMMENT "Packaging the Vamp plug-ins")

elseif(APPLE) # APPLE

  set(VPP_PACKAGE "${VPP_DIR}/${VPP_NAME}-MacOS.pkg")
  file(MAKE_DIRECTORY ${VPP_DIR})

  set(VPP_TEMP_DIR "${CMAKE_CURRENT_BINARY_DIR}/PkgTemp")
  set(VPP_PACKAGE_SCRIPT "${VPP_TEMP_DIR}/package.sh")
  set(VPP_DISRIB_XML "${VPP_TEMP_DIR}/distribution.xml")
  set(VPP_TEMP1 "${VPP_TEMP_DIR}/temp1.xml")
  set(VPP_TEMP2 "${VPP_TEMP_DIR}/temp2.xml")
  set(VPP_TEMP3 "${VPP_TEMP_DIR}/temp3.xml")
  set(VPP_NOTARIZE_LOG "${VPP_TEMP_DIR}/notarize.log")
  set(VPP_INFO_LOG "${VPP_TEMP_DIR}/info.log")
  
  file(WRITE ${VPP_PACKAGE_SCRIPT} "#!/bin/sh\n\n")
  file(CHMOD ${VPP_PACKAGE_SCRIPT} PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)

  if(EXISTS ${VPP_CHANGELOG_FILE})
    file(COPY ${VPP_CHANGELOG_FILE} DESTINATION ${VPP_TEMP_DIR})
  endif()

  if(DEFINED CMAKE_OSX_ARCHITECTURES AND NOT CMAKE_OSX_ARCHITECTURES STREQUAL "")
    if(CMAKE_OSX_ARCHITECTURES STREQUAL "$(ARCHS_STANDARD)")
      set(HOST_ARCH "x86_64,arm64")
    else()
      set(HOST_ARCH "${CMAKE_OSX_ARCHITECTURES}")
    endif()
  else()
    set(HOST_ARCH "${CMAKE_SYSTEM_PROCESSOR}")
  endif()

  file(WRITE ${VPP_TEMP1} "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n")
  file(APPEND ${VPP_TEMP1} "<installer-gui-script minSpecVersion=\"1\">\n")
  file(APPEND ${VPP_TEMP1} "    <title>${VPP_NAME} v${VPP_BUILD_TAG}</title>\n")
  if(EXISTS ${VPP_ABOUT_FILE})
  file(APPEND ${VPP_TEMP1} "    <readme file=\"${VPP_ABOUT_FILE}\"/>\n")
  endif()
  if(EXISTS "${VPP_ICON_FILE}")
    file(APPEND ${VPP_TEMP1} "    <background file=\"${VPP_ICON_FILE}\" alignment=\"bottomleft\"/>\n")
  endif()
  if(EXISTS "${VPP_ICON_DARK_FILE}")
    file(APPEND ${VPP_TEMP1} "    <background-darkAqua file=\"${VPP_ICON_DARK_FILE}\" alignment=\"bottomleft\"/>\n")
  endif()
  file(APPEND ${VPP_TEMP1} "    <options require-scripts=\"false\" customize=\"always\" hostArchitectures=\"${HOST_ARCH}\" rootVolumeOnly=\"true\"/>\n")
  file(WRITE ${VPP_TEMP2} "    <choices-outline>\n")
  file(WRITE ${VPP_TEMP3} "    </choices-outline>\n")

  function(vpp_add_file file destination)
    get_filename_component(file_name ${file} NAME)
    get_filename_component(file_name_we ${file} NAME_WE)
    string(REPLACE " " "_" file_name_we ${file_name_we})
    string(TOLOWER "com.${VPP_COMPANY}.${file_name}.vamp.pkg" VPP_PACKAGE_UID)

    file(MAKE_DIRECTORY ${VPP_TEMP_DIR}/${file_name_we})
    file(COPY ${file} DESTINATION ${VPP_TEMP_DIR}/${file_name_we})
   
    file(APPEND ${VPP_TEMP1} "    <pkg-ref id=\"${VPP_PACKAGE_UID}\"/>\n")
    file(APPEND ${VPP_TEMP2} "        <line choice=\"${VPP_PACKAGE_UID}\"/>\n")
    file(APPEND ${VPP_TEMP3} "    <choice id=\"${VPP_PACKAGE_UID}\" visible=\"true\" start_selected=\"true\" title=\"${file_name}\"><pkg-ref id=\"${VPP_PACKAGE_UID}\"/></choice><pkg-ref id=\"${VPP_PACKAGE_UID}\" version=\"${VPP_BUILD_TAG}\" onConclusion=\"none\">${file_name}.pkg</pkg-ref>\n")

    if(VPP_NOTARIZE)
      set(PLUGIN_PKG_SCRIPT "${VPP_TEMP_DIR}/${file_name_we}.sh")
      file(WRITE ${PLUGIN_PKG_SCRIPT} "#!/bin/sh\n\n")
      file(CHMOD ${PLUGIN_PKG_SCRIPT} PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
      file(APPEND ${PLUGIN_PKG_SCRIPT} "codesign --sign \"${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT}\" --entitlements \"${VPP_CODESIGN_APPLE_ENTITLEMENTS}\" -f -o runtime --timestamp \"${VPP_TEMP_DIR}/${file_name_we}/${file_name}\"\n")
      file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgbuild --sign \"${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT}\" --timestamp --root \"${VPP_TEMP_DIR}/${file_name_we}\" --identifier \"${VPP_PACKAGE_UID}\" --version \"${VPP_BUILD_TAG}\" --install-location \"${destination}/\" \"${VPP_TEMP_DIR}/${file_name}.pkg\"\n")
      file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgutil --check-signature \"${VPP_TEMP_DIR}/${file_name}.pkg\"\n")
      add_custom_target(${file_name_we}_package COMMAND ${PLUGIN_PKG_SCRIPT})
    else()
      add_custom_target(${file_name_we}_package COMMAND pkgbuild --root "${VPP_TEMP_DIR}/${file_name_we}" --identifier "${VPP_PACKAGE_UID}" --version "${VPP_BUILD_TAG}" --install-location "${destination}/" "${VPP_TEMP_DIR}/${file_name}.pkg")
    endif()

    add_dependencies(${VPP_NAME}_package ${file_name_we}_package)
  endfunction()
  

  function(vpp_add_plugin_imp target outputname catfile copyright)
    set(PLUGIN_NAME "${outputname}")

    vpp_prepare_vamp_bundle(${target} "${outputname}" "${catfile}" "${copyright}")

    get_target_property(PLUGIN_TYPE ${target} TYPE)
    message(STATUS "Adding plugin ${PLUGIN_NAME} to the package with type ${PLUGIN_TYPE}")

    # For a bundle, a postinstall script removes the files that may have been installed
    # by the previous versions of the plugin, hence only the bundle remains installed.
    set(VPP_PKG_SCRIPTS_ARGS)
    if(PLUGIN_TYPE STREQUAL "MODULE_LIBRARY")
      set(VPP_PLUGIN_SCRIPTS_DIR "${VPP_TEMP_DIR}/${target}-scripts")
      file(MAKE_DIRECTORY ${VPP_PLUGIN_SCRIPTS_DIR})
      file(WRITE ${VPP_PLUGIN_SCRIPTS_DIR}/postinstall "#!/bin/sh\n\n")
      file(APPEND ${VPP_PLUGIN_SCRIPTS_DIR}/postinstall "rm -f \"/Library/Audio/Plug-Ins/Vamp/${PLUGIN_NAME}.dylib\"\n")
      file(APPEND ${VPP_PLUGIN_SCRIPTS_DIR}/postinstall "rm -f \"/Library/Audio/Plug-Ins/Vamp/${PLUGIN_NAME}.cat\"\n")
      file(APPEND ${VPP_PLUGIN_SCRIPTS_DIR}/postinstall "exit 0\n")
      file(CHMOD ${VPP_PLUGIN_SCRIPTS_DIR}/postinstall PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)
      set(VPP_PKG_SCRIPTS_ARGS --scripts "${VPP_PLUGIN_SCRIPTS_DIR}")
    endif()

    string(TOLOWER "com.${VPP_COMPANY}.${PLUGIN_NAME}.vamp.pkg" VPP_PACKAGE_UID)

    # For a bundle, only the bundle is copied in a dedicated root directory of the package
    # because the directory of the bundle can contain other targets (e.g. the test executables
    # generated in the directory of the build type by Xcode) that must not be installed.
    set(VPP_PLUGIN_ROOT_DIR "${VPP_TEMP_DIR}/${target}-root")

    file(APPEND ${VPP_TEMP1} "    <pkg-ref id=\"${VPP_PACKAGE_UID}\"/>\n")
    file(APPEND ${VPP_TEMP2} "        <line choice=\"${VPP_PACKAGE_UID}\"/>\n")
    file(APPEND ${VPP_TEMP3} "    <choice id=\"${VPP_PACKAGE_UID}\" visible=\"true\" start_selected=\"true\" title=\"${PLUGIN_NAME}\"><pkg-ref id=\"${VPP_PACKAGE_UID}\"/></choice><pkg-ref id=\"${VPP_PACKAGE_UID}\" version=\"${VPP_BUILD_TAG}\" onConclusion=\"none\">${target}.pkg</pkg-ref>\n")

    if(VPP_NOTARIZE)
      set(PLUGIN_PKG_SCRIPT "${VPP_TEMP_DIR}/${target}.sh")
      file(WRITE ${PLUGIN_PKG_SCRIPT} "#!/bin/sh\n\n")
      file(CHMOD ${PLUGIN_PKG_SCRIPT} PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)

      if(PLUGIN_TYPE STREQUAL "MODULE_LIBRARY")
        add_custom_target(${target}_package COMMAND ${PLUGIN_PKG_SCRIPT} $<TARGET_BUNDLE_DIR:${target}>)
        
        file(APPEND ${PLUGIN_PKG_SCRIPT} "codesign --sign \"${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT}\" --entitlements \"${VPP_CODESIGN_APPLE_ENTITLEMENTS}\" --deep -f -o runtime --timestamp \"$1\"\n")
        file(APPEND ${PLUGIN_PKG_SCRIPT} "rm -rf \"${VPP_PLUGIN_ROOT_DIR}\"\n")
        file(APPEND ${PLUGIN_PKG_SCRIPT} "mkdir -p \"${VPP_PLUGIN_ROOT_DIR}\"\n")
        file(APPEND ${PLUGIN_PKG_SCRIPT} "ditto \"$1\" \"${VPP_PLUGIN_ROOT_DIR}/${PLUGIN_NAME}.vamp\"\n")

        if(CMAKE_OSX_DEPLOYMENT_TARGET)
          file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgbuild --sign \"${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT}\" --timestamp --root \"${VPP_PLUGIN_ROOT_DIR}\" --scripts \"${VPP_PLUGIN_SCRIPTS_DIR}\" --identifier \"${VPP_PACKAGE_UID}\" --version \"${VPP_BUILD_TAG}\" --install-location \"/Library/Audio/Plug-Ins/Vamp/\" --min-os-version \"${CMAKE_OSX_DEPLOYMENT_TARGET}\" \"${VPP_TEMP_DIR}/${target}.pkg\"\n")
        else()
          file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgbuild --sign \"${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT}\" --timestamp --root \"${VPP_PLUGIN_ROOT_DIR}\" --scripts \"${VPP_PLUGIN_SCRIPTS_DIR}\" --identifier \"${VPP_PACKAGE_UID}\" --version \"${VPP_BUILD_TAG}\" --install-location \"/Library/Audio/Plug-Ins/Vamp/\" \"${VPP_TEMP_DIR}/${target}.pkg\"\n")
        endif()
      else()
        add_custom_target(${target}_package COMMAND ${PLUGIN_PKG_SCRIPT} $<TARGET_FILE_DIR:${target}>)
        
        file(APPEND ${PLUGIN_PKG_SCRIPT} "codesign --sign \"${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT}\" --entitlements \"${VPP_CODESIGN_APPLE_ENTITLEMENTS}\" -f -o runtime --timestamp \"$1/${PLUGIN_NAME}.cat\"\n")
        file(APPEND ${PLUGIN_PKG_SCRIPT} "codesign --sign \"${VPP_CODESIGN_APPLE_DEV_ID_APPLICATION_CERT}\" --entitlements \"${VPP_CODESIGN_APPLE_ENTITLEMENTS}\" -f -o runtime --timestamp \"$1/${PLUGIN_NAME}.dylib\"\n")

        if(CMAKE_OSX_DEPLOYMENT_TARGET)
          file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgbuild --sign \"${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT}\" --timestamp --root \"$1\" --identifier \"${VPP_PACKAGE_UID}\" --version \"${VPP_BUILD_TAG}\" --install-location \"/Library/Audio/Plug-Ins/Vamp/\" --min-os-version \"${CMAKE_OSX_DEPLOYMENT_TARGET}\" \"${VPP_TEMP_DIR}/${target}.pkg\"\n")
        else()
          file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgbuild --sign \"${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT}\" --timestamp --root \"$1\" --identifier \"${VPP_PACKAGE_UID}\" --version \"${VPP_BUILD_TAG}\" --install-location \"/Library/Audio/Plug-Ins/Vamp/\" \"${VPP_TEMP_DIR}/${target}.pkg\"\n")
        endif()
      endif()

      file(APPEND ${PLUGIN_PKG_SCRIPT} "pkgutil --check-signature \"${VPP_TEMP_DIR}/${target}.pkg\"\n")
    else()
      if(CMAKE_OSX_DEPLOYMENT_TARGET)
        set(VPP_PKG_MIN_OS_ARGS --min-os-version "${CMAKE_OSX_DEPLOYMENT_TARGET}")
      else()
        set(VPP_PKG_MIN_OS_ARGS)
      endif()
      if(PLUGIN_TYPE STREQUAL "MODULE_LIBRARY")
        # The root of the package is a directory that only contains the bundle (the directory
        # of the binary is the Contents/MacOS directory of the bundle)
        add_custom_target(${target}_package
          COMMAND ${CMAKE_COMMAND} -E rm -rf "${VPP_PLUGIN_ROOT_DIR}"
          COMMAND ${CMAKE_COMMAND} -E make_directory "${VPP_PLUGIN_ROOT_DIR}"
          COMMAND ditto "$<TARGET_BUNDLE_DIR:${target}>" "${VPP_PLUGIN_ROOT_DIR}/${PLUGIN_NAME}.vamp"
          COMMAND pkgbuild --root "${VPP_PLUGIN_ROOT_DIR}" ${VPP_PKG_SCRIPTS_ARGS} --identifier "${VPP_PACKAGE_UID}" --version "${VPP_BUILD_TAG}" --install-location "/Library/Audio/Plug-Ins/Vamp/" ${VPP_PKG_MIN_OS_ARGS} "${VPP_TEMP_DIR}/${target}.pkg"
          VERBATIM
        )
      else()
        add_custom_target(${target}_package COMMAND pkgbuild --root $<TARGET_FILE_DIR:${target}> --identifier "${VPP_PACKAGE_UID}" --version "${VPP_BUILD_TAG}" --install-location "/Library/Audio/Plug-Ins/Vamp/" ${VPP_PKG_MIN_OS_ARGS} "${VPP_TEMP_DIR}/${target}.pkg")
      endif()
    endif()

    add_dependencies(${target}_package ${target})
    add_dependencies(${VPP_NAME}_package ${target}_package)
  endfunction(vpp_add_plugin_imp)

  file(APPEND ${VPP_PACKAGE_SCRIPT} "cat ${VPP_TEMP1} ${VPP_TEMP2} ${VPP_TEMP3} > \"${VPP_DISRIB_XML}\"\n")
  file(APPEND ${VPP_PACKAGE_SCRIPT} "echo \"</installer-gui-script>\\n\" >> \"${VPP_DISRIB_XML}\"\n")
  if(VPP_NOTARIZE)
    file(APPEND ${VPP_PACKAGE_SCRIPT} "productbuild --sign \"${VPP_CODESIGN_APPLE_DEV_ID_INSTALLER_CERT}\" --timestamp --distribution \"${VPP_DISRIB_XML}\" --package-path \"${VPP_TEMP_DIR}\" \"${VPP_PACKAGE}\"\n")
    file(APPEND ${VPP_PACKAGE_SCRIPT} "xcrun notarytool submit \"${VPP_PACKAGE}\" --keychain-profile \"${VPP_CODESIGN_APPLE_KEYCHAIN_PROFILE_INSTALLER}\" --wait > \"${VPP_NOTARIZE_LOG}\" 2>&1\n")
    file(APPEND ${VPP_PACKAGE_SCRIPT} "notaryid=$(awk '/^  id:/{sub(/^  id:/, \"\"); print; exit}' \"${VPP_NOTARIZE_LOG}\")\n")
    file(APPEND ${VPP_PACKAGE_SCRIPT} "xcrun notarytool log $notaryid --keychain-profile \"${VPP_CODESIGN_APPLE_KEYCHAIN_PROFILE_INSTALLER}\" > \"${VPP_INFO_LOG}\" 2>&1\n")
    file(APPEND ${VPP_PACKAGE_SCRIPT} "xcrun stapler staple \"${VPP_PACKAGE}\"\n")
    file(APPEND ${VPP_PACKAGE_SCRIPT} "spctl -a -vvv -t install \"${VPP_PACKAGE}\"\n")
  else()
    file(APPEND ${VPP_PACKAGE_SCRIPT} "productbuild --distribution \"${VPP_DISRIB_XML}\" --package-path \"${VPP_TEMP_DIR}\" \"${VPP_PACKAGE}\"\n")
  endif()

  add_custom_target(${VPP_NAME}_package ALL COMMAND ${VPP_PACKAGE_SCRIPT})

elseif(UNIX) # LINUX

  set(VPP_PACKAGE "${VPP_DIR}/${VPP_NAME}-Linux.zip")
  file(MAKE_DIRECTORY ${VPP_DIR})
  set(VPP_TEMP_DIR "${CMAKE_CURRENT_BINARY_DIR}/${VPP_NAME}")
  file(MAKE_DIRECTORY ${VPP_TEMP_DIR})

  if(EXISTS ${VPP_ABOUT_FILE})
    file(COPY ${VPP_ABOUT_FILE} DESTINATION ${VPP_TEMP_DIR})
  endif()

  if(EXISTS ${VPP_CHANGELOG_FILE})
    file(COPY ${VPP_CHANGELOG_FILE} DESTINATION ${VPP_TEMP_DIR})
  endif()
  
  set(VPP_INSTALL_SCRIPT "${VPP_TEMP_DIR}/Install.sh")
  file(WRITE ${VPP_INSTALL_SCRIPT} "#!/bin/sh\n\n")
  file(APPEND ${VPP_INSTALL_SCRIPT} "ThisPath=\"$( cd -- \"$(dirname \"$0\")\" >/dev/null 2>&1 ; pwd -P )\"\n")
  file(APPEND ${VPP_INSTALL_SCRIPT} "mkdir -p $HOME/vamp\n")
  file(CHMOD ${VPP_INSTALL_SCRIPT} PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)

  set(VPP_UNINSTALL_SCRIPT "${VPP_TEMP_DIR}/Uninstall.sh")
  file(WRITE ${VPP_UNINSTALL_SCRIPT} "#!/bin/sh\n\n")
  file(CHMOD ${VPP_UNINSTALL_SCRIPT} PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE)

  function(vpp_add_file file destination)
    get_filename_component(file_name ${file} NAME)
    get_filename_component(file_name_we ${file} NAME_WE)
    string(REPLACE " " "_" file_name_we ${file_name_we})
    file(APPEND ${VPP_INSTALL_SCRIPT} "cp -f $ThisPath/${file_name} ${destination}\n")
    file(APPEND ${VPP_UNINSTALL_SCRIPT} "rm -f ${destination}/${file_name}\n")
    add_custom_target(${file_name_we}_package COMMAND ${CMAKE_COMMAND} -E copy ${file} ${VPP_TEMP_DIR})
    add_dependencies(${VPP_NAME}_package ${file_name_we}_package)
  endfunction()

  function(vpp_add_plugin_imp target outputname catfile copyright)
    set(PLUGIN_NAME "${outputname}")

    vpp_prepare_vamp_bundle(${target} "${outputname}" "${catfile}" "${copyright}")

    file(MAKE_DIRECTORY ${VPP_TEMP_DIR}/${PLUGIN_NAME}.vamp)

    # Remove the files that may have been installed by the previous versions of the plugin
    file(APPEND ${VPP_INSTALL_SCRIPT} "rm -f $HOME/vamp/${PLUGIN_NAME}.so\n")
    file(APPEND ${VPP_INSTALL_SCRIPT} "rm -f $HOME/vamp/${PLUGIN_NAME}.cat\n")
    file(APPEND ${VPP_INSTALL_SCRIPT} "cp -rf $ThisPath/${PLUGIN_NAME}.vamp $HOME/vamp\n")
    file(APPEND ${VPP_UNINSTALL_SCRIPT} "rm -rf $HOME/vamp/${PLUGIN_NAME}.vamp\n")

    # The dynamic library is generated in the Contents directory of the bundle,
    # hence the bundle directory is two levels above the directory of the library.
    add_custom_target(${target}_package
      COMMAND ${CMAKE_COMMAND} -E copy_directory "$<TARGET_FILE_DIR:${target}>/../.." ${VPP_TEMP_DIR}/${PLUGIN_NAME}.vamp
    )

    add_dependencies(${target}_package ${target})
    add_dependencies(${VPP_NAME}_package ${target}_package)
  endfunction(vpp_add_plugin_imp)

  # The package is a zip archive that contains the files of the temporary directory directly,
  # hence the files are extracted at the root of the destination directory.
  add_custom_target(${VPP_NAME}_package ALL COMMAND ${CMAKE_COMMAND} -E chdir ${VPP_TEMP_DIR} ${CMAKE_COMMAND} -E tar cf ${VPP_PACKAGE} --format=zip .)

endif()

# Setup the install rules for a plugin target
function(vpp_set_plugin_install target)
  function(vpp_set_install_imp target destination)
    get_target_property(TARGET_OUTPUT_NAME ${target} LIBRARY_OUTPUT_NAME)
    if(NOT TARGET_OUTPUT_NAME)
      get_target_property(TARGET_OUTPUT_NAME ${target} OUTPUT_NAME)
    endif()
    if(NOT TARGET_OUTPUT_NAME)
      set(TARGET_OUTPUT_NAME "${target}")
    endif()

    get_target_property(TARGET_BUNDLE ${target} BUNDLE)
    if(TARGET_BUNDLE)
      if(APPLE)
        # The plugin is a bundle, the cat file is embedded in the bundle resources
        install(TARGETS ${target} 
          BUNDLE DESTINATION "${destination}"
          LIBRARY DESTINATION "${destination}"
          RUNTIME DESTINATION "${destination}")
      else()
        # The dynamic library is generated in the Contents directory of the bundle,
        # hence the contents of the bundle are one level above the directory of the library.
        install(DIRECTORY "$<TARGET_FILE_DIR:${target}>/../" DESTINATION "${destination}/${TARGET_OUTPUT_NAME}.vamp/Contents")
      endif()
    else()
      install(TARGETS ${target} RUNTIME LIBRARY DESTINATION ${destination} PERMISSIONS OWNER_WRITE)
      install(FILES "$<TARGET_FILE_DIR:${target}>/${TARGET_OUTPUT_NAME}.cat" DESTINATION ${destination})
    endif()
  endfunction(vpp_set_install_imp)
  
  if(APPLE)
    vpp_set_install_imp(${target} "/Library/Audio/Plug-Ins/Vamp/")
  elseif(UNIX)
    vpp_set_install_imp(${target} "~/vamp/")
  elseif(WIN32)
    cmake_path(CONVERT "$ENV{PROGRAMFILES}/Vamp Plugins/" TO_CMAKE_PATH_LIST WIN_INSTALL_PATH NORMALIZE)
    vpp_set_install_imp(${target} "${WIN_INSTALL_PATH}")
  endif()
endfunction(vpp_set_plugin_install)

# Setup the debug rules for a plugin target with the Partiels application
function(vpp_set_plugin_debug target file)
  if(NOT PARTIELS_EXE)
    set(PREVIOUS_CMAKE_FIND_APPBUNDLE ${CMAKE_FIND_APPBUNDLE})
    set(CMAKE_FIND_APPBUNDLE "FIRST")

    if(PARTIELS_EXE_HINT_PATH)
      find_program(PARTIELS_EXE "Partiels" HINTS ${PARTIELS_EXE_HINT_PATH} NO_DEFAULT_PATH)
    elseif(DEFINED ENV{PARTIELS_EXE_HINT_PATH})
      find_program(PARTIELS_EXE "Partiels" HINTS $ENV{PARTIELS_EXE_HINT_PATH} NO_DEFAULT_PATH)
    else()
      find_program(PARTIELS_EXE "Partiels")
    endif()

    if(PARTIELS_EXE)
      if(NOT IS_DIRECTORY ${PARTIELS_EXE}) 
        cmake_path(GET PARTIELS_EXE PARENT_PATH PARTIELS_EXE_PARENT)
        cmake_path(SET PARTIELS_EXE NORMALIZE "${PARTIELS_EXE_PARENT}/../../")
      endif()
    else()
      message(WARNING "Partiels executable not found")
    endif()

    set(CMAKE_FIND_APPBUNDLE ${PREVIOUS_CMAKE_FIND_APPBUNDLE})
  endif()

  if(PARTIELS_EXE)
    message(STATUS "Debugging ${target} with ${PARTIELS_EXE}")
    get_target_property(TARGET_OUTPUT_NAME ${target} OUTPUT_NAME)
    if(NOT TARGET_OUTPUT_NAME)
      set(TARGET_OUTPUT_NAME "${target}")
    endif()
    set_target_properties(${target} PROPERTIES XCODE_SCHEME_EXECUTABLE ${PARTIELS_EXE})
    set_target_properties(${target} PROPERTIES XCODE_SCHEME_ARGUMENTS ${file})
    set_target_properties(${target} PROPERTIES XCODE_SCHEME_ENVIRONMENT "VAMP_PATH=${CMAKE_CURRENT_BINARY_DIR}/Debug/${TARGET_OUTPUT_NAME}.vamp/Contents/MacOS")
  endif()
endfunction(vpp_set_plugin_debug)

# Downloads the Vamp Plugin Tester and create a CMake test for the plugin target.
# The plugin is packaged in a Vamp bundle in which the dynamic library is generated,
# hence the Vamp path of the test is the directory that contains the library:
# the hosts browse this directory to discover and load the plugin. Note that the
# binary of a macOS bundle has no extension, therefore a symlink to the library
# must be generated next to it so that the hosts can discover the plugin.
# The tests are run with ctest, hence enable_testing() must have been called
# in the top-level CMakeLists file of the project that includes the packager.
function(vpp_enable_vamp_plugin_tester target)
  if(APPLE)
    if(NOT EXISTS ${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester/vamp-plugin-tester)
      file(DOWNLOAD "https://github.com/pierreguillot/vamp-plugin-tester/releases/download/1.1/vamp-plugin-tester-1.1-osx-arm.zip" "${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester.tar.gz")
      file(ARCHIVE_EXTRACT INPUT "${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester.tar.gz" DESTINATION ${CMAKE_CURRENT_BINARY_DIR})
    endif()
  elseif(UNIX)
    if(NOT EXISTS ${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester/vamp-plugin-tester)
      file(DOWNLOAD "https://github.com/pierreguillot/vamp-plugin-tester/releases/download/1.1/vamp-plugin-tester-1.1-linux64.tar.gz" "${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester.tar.gz")
      file(ARCHIVE_EXTRACT INPUT "${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester.tar.gz" DESTINATION ${CMAKE_CURRENT_BINARY_DIR})
    endif()
  elseif(WIN32)
    if(NOT EXISTS ${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester/vamp-plugin-tester.exe)
      file(DOWNLOAD "https://github.com/pierreguillot/vamp-plugin-tester/releases/download/1.1/vamp-plugin-tester-1.1a-win64.zip" "${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester.zip")
      file(ARCHIVE_EXTRACT INPUT "${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester.zip" DESTINATION ${CMAKE_CURRENT_BINARY_DIR})
    endif()
  endif()

  # The arguments of the command line of the vamp plugin tester, except the
  # TIMEOUT keyword and its value that defines the timeout in seconds of the
  # test (no timeout when it is not provided or when the value is zero).
  set(ARG_CLI_OPTIONS)
  set(ARG_TIMEOUT)
  set(VPP_PARSE_TIMEOUT OFF)
  foreach(VPP_ARG IN LISTS ARGN)
    if(VPP_PARSE_TIMEOUT)
      set(ARG_TIMEOUT "${VPP_ARG}")
      set(VPP_PARSE_TIMEOUT OFF)
    elseif(VPP_ARG STREQUAL "TIMEOUT")
      set(VPP_PARSE_TIMEOUT ON)
    else()
      list(APPEND ARG_CLI_OPTIONS "${VPP_ARG}")
    endif()
  endforeach()

  if(NOT ARG_CLI_OPTIONS)
    set(ARG_CLI_OPTIONS --all)
  endif()

  message(STATUS "Test with: ${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester/vamp-plugin-tester ${ARG_CLI_OPTIONS}")
  add_test(NAME VampPluginTester COMMAND ${CMAKE_CURRENT_BINARY_DIR}/vamp-plugin-tester/vamp-plugin-tester ${ARG_CLI_OPTIONS} COMMAND_EXPAND_LISTS)
  if(ARG_TIMEOUT)
    set_tests_properties(VampPluginTester PROPERTIES ENVIRONMENT "VAMP_PATH=$<TARGET_FILE_DIR:${target}>" TIMEOUT ${ARG_TIMEOUT})
  else()
    set_tests_properties(VampPluginTester PROPERTIES ENVIRONMENT "VAMP_PATH=$<TARGET_FILE_DIR:${target}>")
  endif()
  if(WIN32)
    # On Windows the loader does not search the directory of the dynamic library
    # for its dependencies, hence the libraries that are copied next to the
    # plugin in the Contents directory of the Vamp bundle are not found by the
    # vamp plugin tester. The directory of the plugin is prepended to the PATH
    # of the test so that its dependencies are resolved.
    set_tests_properties(VampPluginTester PROPERTIES ENVIRONMENT_MODIFICATION "PATH=path_list_prepend:$<TARGET_FILE_DIR:${target}>")
  endif()
endfunction(vpp_enable_vamp_plugin_tester)

# Creates clang-format targets to check and apply the format
# to the sources (all the arguments following the prefix name,
# a list or several lists of sources)
function(vpp_create_clang_format_targets prefixname sources)
  set(VPP_FORMAT_SOURCES ${sources} ${ARGN})
  find_program(CLANG_FORMAT_EXE "clang-format" HINTS "C:/Program Files/LLVM/bin")
  if(CLANG_FORMAT_EXE)
    add_custom_target(${prefixname}_check_format ${CLANG_FORMAT_EXE} --Werror --dry-run --verbose -style=file ${VPP_FORMAT_SOURCES})
    add_custom_target(${prefixname}_apply_format ${CLANG_FORMAT_EXE} -i -style=file ${VPP_FORMAT_SOURCES})
  else()
    message(STATUS "Clang Format targets cannot be generated because clang-format is not found")
  endif()
endfunction(vpp_create_clang_format_targets)

# Creates a manual target that generates a PDF from a markdown file
# The mdpdf executable is required
# The string APPVERSION is replaced by the version of the project
# The relative paths are replaced by the absolute paths
function(vpp_create_manual_target prefixname source version)
  set(VPP_MANUAL_DIR ${CMAKE_CURRENT_BINARY_DIR}/Manual)
  file(MAKE_DIRECTORY ${VPP_MANUAL_DIR})
  get_filename_component(file_name ${source} NAME_WE)
  get_filename_component(file_directory ${source} DIRECTORY)

  file(READ ${source} MANUAL_CONTENT)
  string(REPLACE "APPVERSION" "${version}" MANUAL_CONTENT ${MANUAL_CONTENT})
  string(REPLACE "src=\"../" "src=\"${file_directory}/" MANUAL_CONTENT ${MANUAL_CONTENT})
  file(WRITE ${CMAKE_CURRENT_BINARY_DIR}/${file_name}.md ${MANUAL_CONTENT})

  find_program(MDPDF_EXE "mdpdf")
  if(MDPDF_EXE)
    add_custom_target(${prefixname}_manual COMMAND ${MDPDF_EXE} ${CMAKE_CURRENT_BINARY_DIR}/${file_name}.md ${VPP_MANUAL_DIR}/${file_name}.pdf VERBATIM)
  else()
    message(STATUS "Manual target cannot be generated because mdpdf is not found")
  endif()
endfunction(vpp_create_manual_target)


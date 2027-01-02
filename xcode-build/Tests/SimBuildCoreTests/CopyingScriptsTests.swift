import Testing
@testable import SimBuildCore

struct CopyingScriptsTests {
    private func copies(_ text: String) -> Bool { ScriptPhase(name: "Script", shell: "/bin/sh", script: text, inputs: [], outputs: [], inputFileLists: [], outputFileLists: [], alwaysOutOfDate: false, beforeSources: false).onlyCopies }

    @Test func copyingIsKnown() {
        #expect(copies("""
            # exit 0
            reader="${SRCROOT}/Assets/reader-mode"
            [[ -e $reader ]] || exit 1

            rsync -zvrt --update "$reader" "${TARGET_BUILD_DIR}/Client.app"
            """))
        #expect(copies("""
            if [ "$CONFIGURATION" = "Debug" ]; then
                cp -R "${PROJECT_DIR}/Debug/" "${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app/"
            fi
            """))
        #expect(copies("""
            case "${CONFIGURATION}" in
              "Debug" | Beta )
                cp -r "$PROJECT_DIR/Dev.plist" \\
                   "${CODESIGNING_FOLDER_PATH}/Service.plist" ;;
              *) echo "none" ;;
            esac
            """))
        #expect(copies("FILE=Service.plist\nif [ ! -f ${PROJECT_DIR}/${FILE} ]\nthen\n echo \"No ${FILE}\"\n exit 1\nfi\ncp \"${PROJECT_DIR}/${FILE}\" ${BUILT_PRODUCTS_DIR}/${PRODUCT_NAME}.app 2>&1"))
    }

    @Test func otherScriptsAreNot() {
        #expect(!copies("swiftlint && cp a \"${TARGET_BUILD_DIR}/b\""))
        #expect(!copies("cp \"$SRCROOT/Dev.plist\" \"$SRCROOT/Current.plist\""))
        #expect(!copies("rm -rf \"${TARGET_BUILD_DIR}/a\"; cp a \"${TARGET_BUILD_DIR}/a\""))
        #expect(!copies("V=$(git rev-parse HEAD); cp a \"${TARGET_BUILD_DIR}/$V\""))
        #expect(!copies("\"${PODS_ROOT}/Fabric/run\"\ncp a \"${TARGET_BUILD_DIR}/a\""))
        #expect(!copies("\"${SRCROOT}/bin/make.sh\" \"${TARGET_BUILD_DIR}/a\""))
    }
}

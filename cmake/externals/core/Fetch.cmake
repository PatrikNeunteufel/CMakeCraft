# cmake/externals/core/Fetch.cmake
# =================================
# FetchContent wrapper with .externals/ caching
#
# Version: 1.2.1
# Date:    2026-12-26
# Status:  Release
# Author:  CMake Architecture Team
#
# Dependencies:
#   - cmake/core/Errors.cmake
#   - cmake/core/Debug.cmake
#   - cmake/core/Json.cmake
#
# Provides:
#   - _fetch_git_external(EXT_NAME EXT_JSON)
#   - _make_external_available(EXT_NAME)
#   - _is_external_populated(EXT_NAME OUT_VAR)
#   - _get_external_source_dir(EXT_NAME OUT_VAR)
#
# Changelog:
#   v1.2.1 (2026-12-26): An empty 'git', 'tag', 'branch' or 'commit' field is
#                        E001. Before, an empty 'git' was E012 and an empty
#                        tag silently fetched the default branch
#                        (CMakeCraft v0.19.0).
#   v1.2.0 (2026-12-18): A FetchContent sub-build configured with another
#                        generator, platform or toolset is removed before
#                        FetchContent runs (W305); E221 if it cannot be
#                        removed. Before, CMake failed inside
#                        __FetchContent_populateSubbuild with "Does not match
#                        the generator used previously" and no remedy
#                        (CMakeCraft v0.16.2).
#   v1.1.0 (2026-08-08): Aborted clones in .externals/ are detected and removed
#                        instead of being mistaken for a cached version. Before,
#                        a half-written .git made the cache check report
#                        "version mismatch"; FetchContent then tried to wipe the
#                        directory itself and its failure message named neither
#                        the cause nor a remedy. New: W303, E219.
#
# Options (CMake Cache):
#   - EXTERNALS_OFFLINE      - Use only cached externals
#   - EXTERNALS_FORCE_FETCH  - Force re-fetch all externals
#
# Used by:
#   - Handler.cmake

include_guard(GLOBAL)

include(FetchContent)

# ==============================================================================
# Configuration
# ==============================================================================

# Central directory for fetched externals (relative to SOURCE_DIR)
set(EXTERNALS_FETCH_ROOT "${CMAKE_SOURCE_DIR}/.externals" CACHE PATH 
    "Directory for fetched externals (shared across all presets)")

# Options
option(EXTERNALS_OFFLINE "Use only cached externals, no network access" OFF)
option(EXTERNALS_FORCE_FETCH "Force re-fetch of all externals" OFF)

# ==============================================================================
# _fetch_git_external - Fetch a Git-based external with caching
# ==============================================================================
#[[
    _fetch_git_external(EXT_NAME EXT_JSON)
    
    Declares a Git-based external for fetching. Uses central .externals/
    directory and skips download if already cached with matching version.
    
    Parameters:
        EXT_NAME - Name of the external
        EXT_JSON - JSON definition containing git, tag/branch/commit
    
    JSON Fields:
        git     - Repository URL (required)
        tag     - Git tag to checkout
        branch  - Git branch to checkout  
        commit  - Git commit hash to checkout
        shallow - Use shallow clone (default: true for tag/branch)
    
    Options (CMake variables):
        EXTERNALS_OFFLINE      - Skip fetch, use cache only
        EXTERNALS_FORCE_FETCH  - Force re-fetch even if cached
    
    Example:
        _fetch_git_external("spdlog" "{\"git\":\"https://...\",\"tag\":\"v1.12.0\"}")
]]
function(_fetch_git_external EXT_NAME EXT_JSON)
    
    # ==========================================================================
    # Extract Git URL
    # ==========================================================================
    
    _json_get_string("${EXT_JSON}" "git" _git_url)
    
    if("${_git_url}" STREQUAL "")
        cmake_fatal("E001" "Fetched external '${EXT_NAME}': 'git' field is empty")
    endif()
    
    # ==========================================================================
    # Extract Version Reference (tag/branch/commit)
    # ==========================================================================
    
    _extract_git_ref("${EXT_NAME}" "${EXT_JSON}" _git_ref _ref_type)
    
    # ==========================================================================
    # Determine Cache Directory
    # ==========================================================================
    
    set(_cache_dir "${EXTERNALS_FETCH_ROOT}/${EXT_NAME}")
    
    dbg(${DBG_COMMON} "[${EXT_NAME}] Git: ${_git_url}" ID EXTERNALS)
    dbg(${DBG_COMMON} "[${EXT_NAME}] ${_ref_type}: ${_git_ref}" ID EXTERNALS)
    dbg(${DBG_RARE} "[${EXT_NAME}] Cache dir: ${_cache_dir}" ID EXTERNALS)
    
    # ==========================================================================
    # Decision Logic: Fetch or Use Cache?
    # ==========================================================================
    
    set(_do_fetch FALSE)
    set(_skip_reason "")
    
    # CHECK 1: Force Fetch?
    if(EXTERNALS_FORCE_FETCH)
        set(_do_fetch TRUE)
        dbg(${DBG_COMMON} "[${EXT_NAME}] Force fetch requested" ID EXTERNALS)
        
    # CHECK 2: Already Cached?
    elseif(EXISTS "${_cache_dir}/.git")
        dbg(${DBG_COMMON} "[${EXT_NAME}] Found in cache: ${_cache_dir}" ID EXTERNALS)

        # A ".git" alone does not mean a usable clone: an aborted first fetch
        # (network loss, Ctrl-C) leaves one behind with no commit checked out.
        # Without this check the version comparison below reports "mismatch"
        # for what is really debris - a diagnosis that sends people looking in
        # the wrong place.
        _is_complete_clone("${EXT_NAME}" "${_cache_dir}" _clone_complete)

        if(NOT _clone_complete)
            if(EXTERNALS_OFFLINE)
                cmake_fatal("E218" "External '${EXT_NAME}': Cache holds an incomplete clone and offline mode is enabled. Delete '${_cache_dir}' and re-run with network access")
            endif()

            cmake_warn("W303" "External '${EXT_NAME}': Incomplete clone in cache (leftover of an aborted fetch) - removing and fetching again: ${_cache_dir}")
            _purge_cache_dir("${EXT_NAME}" "${_cache_dir}")
            set(_do_fetch TRUE)

        else()
            # Check if version matches
            _check_cached_version("${EXT_NAME}" "${_git_ref}" "${_ref_type}" "${_cache_dir}" _version_match)

            if(_version_match)
                set(_do_fetch FALSE)
                set(_skip_reason "cached")
                dbg(${DBG_COMMON} "[${EXT_NAME}] Version OK, skipping fetch" ID EXTERNALS)
            else()
                dbg(${DBG_COMMON} "[${EXT_NAME}] Version mismatch" ID EXTERNALS)

                if(EXTERNALS_OFFLINE)
                    cmake_warn("W302" "External '${EXT_NAME}': Version mismatch but offline mode - using cached")
                    set(_do_fetch FALSE)
                    set(_skip_reason "offline-cached")
                else()
                    set(_do_fetch TRUE)
                endif()
            endif()
        endif()

    # CHECK 3: Directory there, but no .git at all?
    # Same origin as above - a fetch that died before git even got started, or
    # leftovers of a manual copy. FetchContent cannot clone into it either.
    elseif(EXISTS "${_cache_dir}")
        if(EXTERNALS_OFFLINE)
            cmake_fatal("E218" "External '${EXT_NAME}': Cache directory exists but is not a git clone, and offline mode is enabled. Delete '${_cache_dir}' and re-run with network access")
        endif()

        cmake_warn("W303" "External '${EXT_NAME}': Cache directory is not a git clone - removing and fetching again: ${_cache_dir}")
        _purge_cache_dir("${EXT_NAME}" "${_cache_dir}")
        set(_do_fetch TRUE)

    # CHECK 4: Offline Mode without Cache?
    elseif(EXTERNALS_OFFLINE)
        cmake_fatal("E218" "External '${EXT_NAME}': Not cached and offline mode enabled")

    # Not cached, need to fetch
    else()
        set(_do_fetch TRUE)
        dbg(${DBG_COMMON} "[${EXT_NAME}] Not cached, will fetch" ID EXTERNALS)
    endif()
    
    # ==========================================================================
    # Perform Fetch Declaration (if needed)
    # ==========================================================================
    
    if(_do_fetch)
        message(STATUS "[${EXT_NAME}] Fetching from ${_git_url} (${_ref_type}: ${_git_ref})...")
        
        # Ensure .externals/ directory exists
        file(MAKE_DIRECTORY "${EXTERNALS_FETCH_ROOT}")
        
        # Build fetch arguments
        _build_fetch_args("${EXT_JSON}" "${_git_ref}" "${_ref_type}" _fetch_args)
        
        # Convert name to lowercase for FetchContent
        string(TOLOWER "${EXT_NAME}" _ext_lower)
        
        FetchContent_Declare(
            ${_ext_lower}
            GIT_REPOSITORY "${_git_url}"
            ${_fetch_args}
            SOURCE_DIR "${_cache_dir}"
        )
        
        # Mark as needing fetch
        set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_NEEDS_FETCH TRUE)
        
    else()
        message(STATUS "[${EXT_NAME}] Using cached version (${_skip_reason})")
        
        # Mark as not needing fetch
        set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_NEEDS_FETCH FALSE)
    endif()
    
    # ==========================================================================
    # Store Properties
    # ==========================================================================
    
    set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_DECLARED TRUE)
    set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_SOURCE_DIR "${_cache_dir}")
    set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_JSON "${EXT_JSON}")
    set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_GIT_REF "${_git_ref}")
    set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_REF_TYPE "${_ref_type}")
    
endfunction()

# ==============================================================================
# _make_external_available - Actually fetch and make available
# ==============================================================================
#[[
    _make_external_available(EXT_NAME)
    
    Makes a declared external available (downloads if needed).
    Should be called after PreFetch hook and before PostFetch hook.
    
    IMPORTANT: FetchContent_MakeAvailable MUST always be called, even for
    cached externals, because it's what triggers CMake to process the
    external's CMakeLists.txt and create the targets.
    
    Parameters:
        EXT_NAME - Name of the external
    
    Example:
        _make_external_available("spdlog")
]]
function(_make_external_available EXT_NAME)
    string(TOLOWER "${EXT_NAME}" _ext_lower)
    
    get_property(_needs_fetch GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_NEEDS_FETCH)
    get_property(_cache_dir GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_SOURCE_DIR)
    
    # ==========================================================================
    # CRITICAL: FetchContent_MakeAvailable must ALWAYS be called!
    # Even for cached sources, CMake needs to process the CMakeLists.txt
    # to create the targets. The "fetch" part will be skipped if SOURCE_DIR
    # already exists, but the "make available" (add_subdirectory) is required.
    # ==========================================================================
    
    if(_needs_fetch)
        dbg(${DBG_COMMON} "[${EXT_NAME}] Downloading and configuring..." ID EXTERNALS)
    else()
        dbg(${DBG_COMMON} "[${EXT_NAME}] Configuring from cache: ${_cache_dir}" ID EXTERNALS)
        
        # For cached externals, we need to declare them first so MakeAvailable works
        # FetchContent will skip download because SOURCE_DIR exists
        FetchContent_Declare(
            ${_ext_lower}
            SOURCE_DIR "${_cache_dir}"
        )
    endif()
    
    # A sub-build left over from another generator makes FetchContent fail with
    # a message that names neither the directory nor the way out (W305/E221).
    _check_subbuild_generator("${EXT_NAME}" "${_ext_lower}")

    # Suppress excessive CMake output during configure
    set(FETCHCONTENT_QUIET ON)
    
    # This does TWO things:
    # 1. Downloads the source (if not already present) - SKIPPED if cached
    # 2. Calls add_subdirectory() to configure and create targets - ALWAYS NEEDED
    FetchContent_MakeAvailable(${_ext_lower})
    
    # Verify success
    FetchContent_GetProperties(${_ext_lower})
    
    if(${_ext_lower}_POPULATED)
        if(_needs_fetch)
            message(STATUS "[${EXT_NAME}] Fetched and configured successfully")
        else()
            message(STATUS "[${EXT_NAME}] Configured from cache")
        endif()
        dbg(${DBG_RARE} "[${EXT_NAME}] Source: ${${_ext_lower}_SOURCE_DIR}" ID EXTERNALS)
    else()
        cmake_fatal("E202" "Failed for '${EXT_NAME}': FetchContent did not populate")
    endif()
    
    # Verify directory is valid
    if(EXISTS "${_cache_dir}/.git" OR EXISTS "${_cache_dir}/CMakeLists.txt" OR EXISTS "${_cache_dir}/include")
        set_property(GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_POPULATED TRUE)
    else()
        cmake_fatal("E202" "External '${EXT_NAME}': Source directory invalid: ${_cache_dir}")
    endif()
    
endfunction()

# ==============================================================================
# _is_external_populated - Check if external is populated
# ==============================================================================
#[[
    _is_external_populated(EXT_NAME OUT_VAR)
    
    Checks if an external has been successfully fetched/cached.
    
    Parameters:
        EXT_NAME - Name of the external
        OUT_VAR  - Output variable (TRUE/FALSE)
]]
function(_is_external_populated EXT_NAME OUT_VAR)
    get_property(_populated GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_POPULATED)
    
    if(_populated)
        set(${OUT_VAR} TRUE PARENT_SCOPE)
    else()
        set(${OUT_VAR} FALSE PARENT_SCOPE)
    endif()
endfunction()

# ==============================================================================
# _get_external_source_dir - Get source directory of fetched external
# ==============================================================================
#[[
    _get_external_source_dir(EXT_NAME OUT_VAR)
    
    Gets the source directory of a fetched external.
    
    Parameters:
        EXT_NAME - Name of the external
        OUT_VAR  - Output variable for source directory path
]]
function(_get_external_source_dir EXT_NAME OUT_VAR)
    get_property(_source_dir GLOBAL PROPERTY EXTERNAL_${EXT_NAME}_SOURCE_DIR)
    set(${OUT_VAR} "${_source_dir}" PARENT_SCOPE)
endfunction()

# ==============================================================================
# Helper: Extract Git Reference
# ==============================================================================
function(_extract_git_ref EXT_NAME EXT_JSON OUT_REF OUT_TYPE)
    _json_has_key("${EXT_JSON}" "tag" _has_tag)
    _json_has_key("${EXT_JSON}" "branch" _has_branch)
    _json_has_key("${EXT_JSON}" "commit" _has_commit)
    
    # Validate: exactly one must be present
    set(_ref_count 0)
    if(_has_tag)
        math(EXPR _ref_count "${_ref_count} + 1")
    endif()
    if(_has_branch)
        math(EXPR _ref_count "${_ref_count} + 1")
    endif()
    if(_has_commit)
        math(EXPR _ref_count "${_ref_count} + 1")
    endif()
    
    if(_ref_count EQUAL 0)
        cmake_fatal("E215" "Fetched external '${EXT_NAME}': No tag/branch/commit specified")
    endif()
    
    if(_ref_count GREATER 1)
        cmake_fatal("E215" "Fetched external '${EXT_NAME}': Multiple version refs specified (use only one of tag/branch/commit)")
    endif()
    
    # Extract the reference
    if(_has_tag)
        set(_type "tag")
    elseif(_has_branch)
        set(_type "branch")
    else()
        set(_type "commit")
    endif()
    _json_get_string("${EXT_JSON}" "${_type}" _ref)

    # Empty: git would take the default branch without a word
    if("${_ref}" STREQUAL "")
        cmake_fatal("E001" "Fetched external '${EXT_NAME}': '${_type}' field is empty")
    endif()

    set(${OUT_REF} "${_ref}" PARENT_SCOPE)
    set(${OUT_TYPE} "${_type}" PARENT_SCOPE)
endfunction()

# ==============================================================================
# Helper: Is the cached directory a usable clone?
# ==============================================================================
#[[
    _is_complete_clone(EXT_NAME CACHE_DIR OUT_OK)

    Decides whether CACHE_DIR holds a clone that can be reasoned about, as
    opposed to the debris of an aborted fetch.

    "git clone" creates .git early and fills it afterwards. If it is
    interrupted - no network, Ctrl-C, a full disk - the directory keeps a .git
    without a checked-out commit. EXISTS "<dir>/.git" is therefore not enough
    to call something cached.

    A resolvable HEAD is the criterion: it exists only once the clone got far
    enough to check something out.

    The check MUST pin git to this directory with --git-dir. Asked from inside
    the directory instead, git walks the tree upwards and answers for the first
    repository it finds - and .externals/ always sits inside the consuming
    project's repository. A broken .git would then be reported complete, with
    the project's own HEAD as the answer. That is the normal case here, not an
    edge case.

    Parameters:
        EXT_NAME  - Mandatory: Name of the external (for debug output)
        CACHE_DIR - Mandatory: Directory to examine
        OUT_OK    - Output: TRUE if the clone is usable

    Note:
        Without a git executable the question cannot be answered. The clone is
        then treated as complete - _check_cached_version reports a mismatch in
        that case anyway, so the external gets fetched again either way.

    Example:
        _is_complete_clone("glfw" "${_cache_dir}" _complete)
]]
function(_is_complete_clone EXT_NAME CACHE_DIR OUT_OK)

    set(${OUT_OK} FALSE PARENT_SCOPE)

    # A plain clone keeps .git as a directory. Anything else (a .git file as
    # used by submodules and worktrees, or no .git at all) is not what belongs
    # in the cache.
    if(NOT IS_DIRECTORY "${CACHE_DIR}/.git")
        dbg(${DBG_RARE} "[${EXT_NAME}] No .git directory - not a usable clone" ID EXTERNALS)
        return()
    endif()

    find_program(_git_exe git)
    if(NOT _git_exe)
        dbg(${DBG_RARE} "[${EXT_NAME}] Git not found, assuming clone is complete" ID EXTERNALS)
        set(${OUT_OK} TRUE PARENT_SCOPE)
        return()
    endif()

    # --git-dir keeps git from walking up into the surrounding project repo.
    execute_process(
        COMMAND "${_git_exe}" --git-dir "${CACHE_DIR}/.git" rev-parse --verify --quiet HEAD
        OUTPUT_QUIET
        ERROR_QUIET
        RESULT_VARIABLE _rc
    )

    if(_rc EQUAL 0)
        set(${OUT_OK} TRUE PARENT_SCOPE)
    else()
        dbg(${DBG_RARE} "[${EXT_NAME}] No resolvable HEAD of its own - incomplete clone" ID EXTERNALS)
    endif()

endfunction()

# ==============================================================================
# Helper: Remove a cache directory
# ==============================================================================
#[[
    _purge_cache_dir(EXT_NAME CACHE_DIR)

    Removes CACHE_DIR completely and makes sure it is gone.

    FetchContent would delete the directory itself before cloning, but if that
    fails its message names neither the directory's role nor a way out. Doing
    it here means the failure can be explained where the context still exists.

    Parameters:
        EXT_NAME  - Mandatory: Name of the external
        CACHE_DIR - Mandatory: Directory to remove

    Errors:
        E219 - if the directory survives the removal

    Example:
        _purge_cache_dir("glfw" "${_cache_dir}")
]]
function(_purge_cache_dir EXT_NAME CACHE_DIR)

    if(NOT EXISTS "${CACHE_DIR}")
        return()
    endif()

    dbg(${DBG_RARE} "[${EXT_NAME}] Removing cache directory: ${CACHE_DIR}" ID EXTERNALS)

    file(REMOVE_RECURSE "${CACHE_DIR}")

    if(EXISTS "${CACHE_DIR}")
        # cmake_fatal takes exactly one message - assemble it first, otherwise
        # everything past the second argument is silently dropped.
        string(CONCAT _msg
            "External '${EXT_NAME}': Could not remove the cache directory\n"
            "    ${CACHE_DIR}\n"
            "  It is left over from an aborted fetch and has to go before the external "
            "can be fetched again.\n"
            "  Usual causes: a program still holds a file in it (editor, file manager, "
            "virus scanner), or the path is longer than the tooling handles.\n"
            "  Remedy: close whatever is using the directory, delete it by hand, "
            "then configure again.")
        cmake_fatal("E219" "${_msg}")
    endif()

endfunction()

# ==============================================================================
# Helper: Does the FetchContent sub-build match the current generator?
# ==============================================================================
#[[
    _check_subbuild_generator(EXT_NAME EXT_LOWER)

    Removes the sub-build of an external (W305) if it was configured with
    another generator, platform or toolset than the current run. Stops with
    E221 only if the directory cannot be removed.

    FetchContent (policy CMP0168 not NEW) configures a small project of its own
    in <FETCHCONTENT_BASE_DIR>/<name>-subbuild and passes -G, -A and -T of the
    current run. That project keeps its own CMakeCache.txt. "--fresh" clears
    only the top-level cache, so after a change of Visual Studio version, or
    of the preset's architecture strategy, CMake stops inside
    __FetchContent_populateSubbuild with "Does not match the generator (or
    platform) used previously" - naming the sub-build, not the remedy.

    The top-level cache cannot be checked here: CMake compares it before it
    reads any CMakeLists.txt.

    Parameters:
        EXT_NAME  - Mandatory: Name of the external (for the message)
        EXT_LOWER - Mandatory: Lower-case name as used by FetchContent

    Warnings / Errors:
        W305 - sub-build of another generator, platform or toolset removed
        E221 - such a sub-build could not be removed

    Example:
        _check_subbuild_generator("glfw" "glfw")
]]
function(_check_subbuild_generator EXT_NAME EXT_LOWER)

    # With CMP0168 NEW FetchContent populates directly: no sub-build is used,
    # and an old one lying around does no harm. The policy exists from CMake
    # 3.30 on; asking an older CMake for it is an error.
    if(POLICY CMP0168)
        cmake_policy(GET CMP0168 _cmp0168)
        if("${_cmp0168}" STREQUAL "NEW")
            return()
        endif()
    endif()

    if(NOT "${FETCHCONTENT_BASE_DIR}" STREQUAL "")
        set(_base "${FETCHCONTENT_BASE_DIR}")
    else()
        set(_base "${CMAKE_BINARY_DIR}/_deps")
    endif()
    set(_subbuild "${_base}/${EXT_LOWER}-subbuild")

    if(NOT EXISTS "${_subbuild}/CMakeCache.txt")
        return()
    endif()

    # A missing entry counts as empty - CMake compares it the same way.
    set(_old_generator "")
    set(_old_platform "")
    set(_old_toolset "")
    file(STRINGS "${_subbuild}/CMakeCache.txt" _lines
         REGEX "^CMAKE_GENERATOR(_PLATFORM|_TOOLSET)?:INTERNAL=")
    foreach(_line IN LISTS _lines)
        if(_line MATCHES "^CMAKE_GENERATOR:INTERNAL=(.*)$")
            set(_old_generator "${CMAKE_MATCH_1}")
        elseif(_line MATCHES "^CMAKE_GENERATOR_PLATFORM:INTERNAL=(.*)$")
            set(_old_platform "${CMAKE_MATCH_1}")
        elseif(_line MATCHES "^CMAKE_GENERATOR_TOOLSET:INTERNAL=(.*)$")
            set(_old_toolset "${CMAKE_MATCH_1}")
        endif()
    endforeach()

    set(_diff "")
    if(NOT "${_old_generator}" STREQUAL "${CMAKE_GENERATOR}")
        string(APPEND _diff "    generator: '${_old_generator}' -> '${CMAKE_GENERATOR}'\n")
    endif()
    if(NOT "${_old_platform}" STREQUAL "${CMAKE_GENERATOR_PLATFORM}")
        string(APPEND _diff "    platform:  '${_old_platform}' -> '${CMAKE_GENERATOR_PLATFORM}'\n")
    endif()
    if(NOT "${_old_toolset}" STREQUAL "${CMAKE_GENERATOR_TOOLSET}")
        string(APPEND _diff "    toolset:   '${_old_toolset}' -> '${CMAKE_GENERATOR_TOOLSET}'\n")
    endif()

    if("${_diff}" STREQUAL "")
        dbg(${DBG_RARE} "[${EXT_NAME}] Sub-build matches the generator: ${_subbuild}" ID EXTERNALS)
        return()
    endif()

    # The sub-build is derived state only: FetchContent sets it up again on
    # every run, and the sources live elsewhere (.externals/). Same handling as
    # an incomplete clone (W303): remove it, say so, go on.
    string(CONCAT _warn
        "External '${EXT_NAME}': FetchContent sub-build of another generator, "
        "platform or toolset - removing it, FetchContent sets it up again:\n"
        "    ${_subbuild}\n"
        "${_diff}"
        "  The build folder comes from another Visual Studio version or another "
        "preset setting; '--fresh' clears only the top-level cache.")
    cmake_warn("W305" "${_warn}")

    file(REMOVE_RECURSE "${_subbuild}")

    if(EXISTS "${_subbuild}")
        # cmake_fatal joins its parts, but one assembled message keeps the layout.
        string(CONCAT _msg
            "External '${EXT_NAME}': Could not remove the FetchContent sub-build\n"
            "    ${_subbuild}\n"
            "  It was configured with another generator, platform or toolset and has "
            "to go before the external can be configured.\n"
            "  Usual cause: a program still holds a file in it (Visual Studio, editor, "
            "file manager, virus scanner).\n"
            "  Remedy: close whatever is using the directory, delete it by hand, then "
            "configure again. The sources in .externals/ stay.")
        cmake_fatal("E221" "${_msg}")
    endif()

endfunction()

# ==============================================================================
# Helper: Check Cached Version
# ==============================================================================
function(_check_cached_version EXT_NAME EXPECTED_REF REF_TYPE CACHE_DIR OUT_MATCH)
    
    # For branches: always consider potentially outdated (could have new commits)
    if("${REF_TYPE}" STREQUAL "branch")
        set(${OUT_MATCH} FALSE PARENT_SCOPE)
        return()
    endif()
    
    # Find git executable
    find_program(_git_exe git)
    if(NOT _git_exe)
        dbg(${DBG_RARE} "[${EXT_NAME}] Git not found, assuming version mismatch" ID EXTERNALS)
        set(${OUT_MATCH} FALSE PARENT_SCOPE)
        return()
    endif()
    
    # Get current HEAD
    execute_process(
        COMMAND "${_git_exe}" rev-parse HEAD
        WORKING_DIRECTORY "${CACHE_DIR}"
        OUTPUT_VARIABLE _current_head
        OUTPUT_STRIP_TRAILING_WHITESPACE
        ERROR_QUIET
        RESULT_VARIABLE _git_result
    )
    
    if(NOT _git_result EQUAL 0)
        dbg(${DBG_RARE} "[${EXT_NAME}] Could not get HEAD, assuming version mismatch" ID EXTERNALS)
        set(${OUT_MATCH} FALSE PARENT_SCOPE)
        return()
    endif()
    
    # For commits: direct comparison
    if("${REF_TYPE}" STREQUAL "commit")
        string(SUBSTRING "${_current_head}" 0 7 _short_head)
        string(SUBSTRING "${EXPECTED_REF}" 0 7 _short_expected)
        
        if("${_short_head}" STREQUAL "${_short_expected}")
            set(${OUT_MATCH} TRUE PARENT_SCOPE)
        else()
            set(${OUT_MATCH} FALSE PARENT_SCOPE)
        endif()
        return()
    endif()
    
    # For tags: check if tag points to current HEAD
    if("${REF_TYPE}" STREQUAL "tag")
        execute_process(
            COMMAND "${_git_exe}" rev-parse "${EXPECTED_REF}^{}"
            WORKING_DIRECTORY "${CACHE_DIR}"
            OUTPUT_VARIABLE _tag_commit
            OUTPUT_STRIP_TRAILING_WHITESPACE
            ERROR_QUIET
            RESULT_VARIABLE _tag_result
        )
        
        if(_tag_result EQUAL 0 AND "${_tag_commit}" STREQUAL "${_current_head}")
            set(${OUT_MATCH} TRUE PARENT_SCOPE)
        else()
            # Tag might not be fetched yet, try checking by describe
            execute_process(
                COMMAND "${_git_exe}" describe --tags --exact-match HEAD
                WORKING_DIRECTORY "${CACHE_DIR}"
                OUTPUT_VARIABLE _head_tag
                OUTPUT_STRIP_TRAILING_WHITESPACE
                ERROR_QUIET
                RESULT_VARIABLE _describe_result
            )
            
            if(_describe_result EQUAL 0 AND "${_head_tag}" STREQUAL "${EXPECTED_REF}")
                set(${OUT_MATCH} TRUE PARENT_SCOPE)
            else()
                set(${OUT_MATCH} FALSE PARENT_SCOPE)
            endif()
        endif()
        return()
    endif()
    
    # Default: no match
    set(${OUT_MATCH} FALSE PARENT_SCOPE)
endfunction()

# ==============================================================================
# Helper: Build Fetch Arguments
# ==============================================================================
function(_build_fetch_args EXT_JSON GIT_REF REF_TYPE OUT_ARGS)
    set(_args "")
    
    # Git reference
    if("${REF_TYPE}" STREQUAL "branch")
        list(APPEND _args GIT_TAG "origin/${GIT_REF}")
    else()
        list(APPEND _args GIT_TAG "${GIT_REF}")
    endif()
    
    # Shallow clone (not for commits, as they require full history)
    if(NOT "${REF_TYPE}" STREQUAL "commit")
        _json_has_key("${EXT_JSON}" "shallow" _has_shallow)
        if(_has_shallow)
            _json_get_bool_from_key("${EXT_JSON}" "shallow" _shallow)
        else()
            set(_shallow TRUE)  # Default: use shallow clone
        endif()
        
        if(_shallow)
            list(APPEND _args GIT_SHALLOW TRUE)
        endif()
    endif()
    
    # Progress output
    list(APPEND _args GIT_PROGRESS TRUE)
    
    set(${OUT_ARGS} ${_args} PARENT_SCOPE)
endfunction()

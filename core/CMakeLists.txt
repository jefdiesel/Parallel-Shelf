cmake_minimum_required(VERSION 3.14)
project(ParallelShelfCoreModule LANGUAGES CXX)

if(DEFINED ENV{LOGOS_MODULE_BUILDER_ROOT})
    include($ENV{LOGOS_MODULE_BUILDER_ROOT}/cmake/LogosModule.cmake)
elseif(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/cmake/LogosModule.cmake")
    include(cmake/LogosModule.cmake)
else()
    message(FATAL_ERROR "LogosModule.cmake not found. Set LOGOS_MODULE_BUILDER_ROOT or ensure logos-module-builder is in your flake inputs.")
endif()

file(READ "${CMAKE_CURRENT_SOURCE_DIR}/metadata.json" METADATA_JSON)
string(JSON MODULE_NAME GET ${METADATA_JSON} name)

find_package(ZLIB REQUIRED)
find_package(Qt6Network REQUIRED)
find_package(zstd QUIET)
if(TARGET zstd::libzstd_shared)
    set(PARALLELSHELF_ZSTD_TARGET zstd::libzstd_shared)
elseif(TARGET zstd::libzstd_static)
    set(PARALLELSHELF_ZSTD_TARGET zstd::libzstd_static)
elseif(TARGET zstd::libzstd)
    set(PARALLELSHELF_ZSTD_TARGET zstd::libzstd)
else()
    find_path(ZSTD_INCLUDE_DIR zstd.h REQUIRED)
    find_library(ZSTD_LIBRARY NAMES zstd libzstd REQUIRED)
    add_library(parallelshelf_zstd UNKNOWN IMPORTED)
    set_target_properties(parallelshelf_zstd PROPERTIES
        IMPORTED_LOCATION "${ZSTD_LIBRARY}"
        INTERFACE_INCLUDE_DIRECTORIES "${ZSTD_INCLUDE_DIR}"
    )
    set(PARALLELSHELF_ZSTD_TARGET parallelshelf_zstd)
endif()

logos_module(
    NAME ${MODULE_NAME}
    SOURCES
        src/parallel_shelf_core_impl.h
        src/parallel_shelf_core_impl.cpp
        src/path_guard.h
        src/file_read.h
        src/version.h
        src/seed.h
        src/free_books.h
        src/incoming.h
        src/lez_network.h
        src/lez_file.h
        src/page_render.h
        src/cover_draw.h
        src/epub.h
        src/pdf_text.h
        src/file_meta.h
    INCLUDE_DIRS src
)

if(TARGET ${MODULE_NAME}_plugin)
    target_link_libraries(${MODULE_NAME}_plugin PRIVATE ZLIB::ZLIB Qt6::Network ${PARALLELSHELF_ZSTD_TARGET})
elseif(TARGET ${MODULE_NAME})
    target_link_libraries(${MODULE_NAME} PRIVATE ZLIB::ZLIB Qt6::Network ${PARALLELSHELF_ZSTD_TARGET})
endif()

# Do not find_package Qt6 Pdf or WebEngine. Linking those into this
# dylib crash-loads logoscore on Mac Basecamp. pdftoppm, pdftotext and pdfinfo are runtime binaries.

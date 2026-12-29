cmake_minimum_required(VERSION 3.5)

set(VCPKG_TARGET_TRIPLET "x64-mingw-custom")
if(UNIX AND NOT APPLE) # Điều kiện cho Linux (bao gồm Ubuntu)
    set(VCPKG_HOST_TRIPLET "x64-linux-dynamic")
elseif(WIN32) # Điều kiện cho Windows
    set(VCPKG_HOST_TRIPLET "x64-mingw-dynamic")
else()
    message(FATAL_ERROR "Unsupported platform for VCPKG_HOST_TRIPLET")
endif()
message(VCPKG_HOST_TRIPLET="${VCPKG_HOST_TRIPLET}")
# set(VCPKG_MANIFEST_INSTALL OFF)
# set(VCPKG_CHAINLOAD_TOOLCHAIN_FILE ${CMAKE_CURRENT_SOURCE_DIR}/toolchain-mingw.cmake)

project(HelloDrogon CXX)

if(NOT DEFINED CMAKE_CXX_STANDARD)
    set(CMAKE_CXX_STANDARD 20)
endif()
option(ENABLE_REFLECTION "Enable experimental C++26 -freflection flag (GCC 16+)" OFF)
include(CheckIncludeFileCXX)

if(WIN32) # Điều kiện cho Windows
    set(VCPKG_INSTALL_OPTIONS "--x-abi-tools-use-exact-versions")
endif()

check_include_file_cxx(any HAS_ANY)
check_include_file_cxx(string_view HAS_STRING_VIEW)
check_include_file_cxx(coroutine HAS_COROUTINE)
if (NOT "${CMAKE_CXX_STANDARD}" STREQUAL "")
    # Do nothing
elseif (HAS_ANY AND HAS_STRING_VIEW AND HAS_COROUTINE)
    set(CMAKE_CXX_STANDARD 20)
elseif (HAS_ANY AND HAS_STRING_VIEW)
    set(CMAKE_CXX_STANDARD 17)
else ()
    set(CMAKE_CXX_STANDARD 14)
endif ()

set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)

add_executable(${PROJECT_NAME} main.cc)
if(ENABLE_REFLECTION AND CMAKE_CXX_STANDARD EQUAL 26)
    target_compile_options(${PROJECT_NAME} PRIVATE -freflection)
endif()

# ##############################################################################
# If you include the drogon source code locally in your project, use this method
# to add drogon 
# add_subdirectory(drogon) 
# target_link_libraries(${PROJECT_NAME} PRIVATE drogon)
#
# and comment out the following lines
find_package(Drogon CONFIG REQUIRED)
if(DEFINED CMAKE_TOOLCHAIN_FILE AND CMAKE_TOOLCHAIN_FILE MATCHES "vcpkg")
    find_package(botan CONFIG REQUIRED)
    find_package(cryptopp CONFIG REQUIRED)
    find_package(mailio CONFIG REQUIRED)
    find_package(Boost REQUIRED COMPONENTS system)
    find_package(Boost REQUIRED COMPONENTS date_time)
    find_package(Boost REQUIRED COMPONENTS pfr)
    find_package(ftplib CONFIG REQUIRED)
    find_package(RdKafka CONFIG REQUIRED)
    find_package(unofficial-modern-cpp-kafka CONFIG REQUIRED)
    find_package(libssh CONFIG REQUIRED)

    target_include_directories(${PROJECT_NAME} PRIVATE ${CMAKE_BINARY_DIR}/vcpkg_installed/x64-mingw-custom/include)
    target_link_directories(${PROJECT_NAME} PRIVATE ${CMAKE_BINARY_DIR}/vcpkg_installed/x64-mingw-custom/lib)
    target_link_libraries(${PROJECT_NAME} PRIVATE Drogon::Drogon fruit RdKafka::rdkafka unofficial::modern-cpp-kafka::modern-cpp-kafka Botan::Botan cryptopp::cryptopp ftplib mailio Boost::system Boost::date_time Boost::pfr ssh)
else()
    find_package(Boost REQUIRED COMPONENTS system date_time regex unit_test_framework)
    find_package(OpenSSL REQUIRED)
    find_package(mailio CONFIG REQUIRED)
    find_package(libssh CONFIG REQUIRED)

    target_include_directories(${PROJECT_NAME} PRIVATE "/usr/include/botan-2" "/usr/local/include")
    target_link_libraries(${PROJECT_NAME} PRIVATE
        Drogon::Drogon
        fruit
        rdkafka
        botan-2
        cryptopp
        ftp
        mailio
        Boost::system
        Boost::date_time
        ssh
        OpenSSL::Crypto)
endif()

# ##############################################################################

if (CMAKE_CXX_STANDARD LESS 17)
    message(FATAL_ERROR "c++17 or higher is required")
elseif (CMAKE_CXX_STANDARD LESS 20)
    message(STATUS "use c++17")
else ()
    message(STATUS "use c++20")
endif ()

aux_source_directory(controllers CTL_SRC)
aux_source_directory(filters FILTER_SRC)
aux_source_directory(plugins PLUGIN_SRC)
aux_source_directory(models MODEL_SRC)
aux_source_directory(utils UTIL_SRC)
aux_source_directory(errors ERROR_SRC)
aux_source_directory(services SERVICE_SRC)
aux_source_directory(dto DTO_SRC)
aux_source_directory(repository REPOSITORY_SRC)
aux_source_directory(plugins PLUGIN_SRC)

# drogon_create_views(${PROJECT_NAME} ${CMAKE_CURRENT_SOURCE_DIR}/views
#                     ${CMAKE_CURRENT_BINARY_DIR})
# use the following line to create views with namespaces.
drogon_create_views(${PROJECT_NAME} ${CMAKE_CURRENT_SOURCE_DIR}/views
                    ${CMAKE_CURRENT_BINARY_DIR} TRUE)
# use the following line to create views with namespace CHANGE_ME prefixed
# and path namespaces.
# drogon_create_views(${PROJECT_NAME} ${CMAKE_CURRENT_SOURCE_DIR}/views
#                     ${CMAKE_CURRENT_BINARY_DIR} TRUE CHANGE_ME)

target_include_directories(${PROJECT_NAME}
                           PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}
                                   ${CMAKE_CURRENT_SOURCE_DIR}/models)
target_sources(${PROJECT_NAME}
               PRIVATE
               ${SRC_DIR}
               ${CTL_SRC}
               ${FILTER_SRC}
               ${PLUGIN_SRC}
               ${MODEL_SRC}
               ${UTIL_SRC}
               ${ERROR_SRC}
               ${SERVICE_SRC}
               ${DTO_SRC}
               ${REPOSITORY_SRC}
               ${PLUGIN_SRC})
# ##############################################################################
# uncomment the following line for dynamically loading views 
# set_property(TARGET ${PROJECT_NAME} PROPERTY ENABLE_EXPORTS ON)

# ##############################################################################

add_subdirectory(test)

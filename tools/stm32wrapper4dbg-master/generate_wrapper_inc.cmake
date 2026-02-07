if(NOT DEFINED BIN_FILE OR NOT DEFINED INC_FILE)
  message(FATAL_ERROR "BIN_FILE and INC_FILE must be defined")
endif()

set(bin_path "${CMAKE_CURRENT_BINARY_DIR}/${BIN_FILE}")
set(inc_path "${CMAKE_CURRENT_BINARY_DIR}/${INC_FILE}")

if(NOT EXISTS "${bin_path}")
  message(FATAL_ERROR "Binary file not found: ${bin_path}")
endif()

find_program(XXD_EXECUTABLE xxd)
if(XXD_EXECUTABLE)
  execute_process(
    COMMAND ${XXD_EXECUTABLE} -i "${bin_path}"
    RESULT_VARIABLE _xxd_res
    OUTPUT_VARIABLE _xxd_out
    ERROR_VARIABLE _xxd_err
  )
  if(NOT _xxd_res EQUAL 0)
    message(FATAL_ERROR "xxd failed: ${_xxd_err}")
  endif()

  # extract bytes between the first '{' and the last '}'
  string(REGEX REPLACE "^[^{]*\\{" "" _bytes "${_xxd_out}")
  string(REGEX REPLACE "\\}[^}]*$" "" _bytes "${_bytes}")
  string(STRIP "${_bytes}" _bytes)

  file(WRITE "${inc_path}" "${_bytes}\n")
else()
  find_program(OD_EXECUTABLE od)
  if(OD_EXECUTABLE)
    execute_process(
      COMMAND ${OD_EXECUTABLE} -An -v -t x1 "${bin_path}"
      RESULT_VARIABLE _od_res
      OUTPUT_VARIABLE _od_out
      ERROR_VARIABLE _od_err
    )
    if(NOT _od_res EQUAL 0)
      message(FATAL_ERROR "od failed: ${_od_err}")
    endif()

    # normalize whitespace, then convert to 0xXX, comma separated
    string(REGEX REPLACE "[ \t\r\n]+" " " _od_clean "${_od_out}")
    string(REGEX REPLACE "([0-9a-fA-F]{2})" "0x\\1, " _bytes "${_od_clean}")
    string(STRIP "${_bytes}" _bytes)

    file(WRITE "${inc_path}" "${_bytes}\n")
  else()
    message(FATAL_ERROR "Neither xxd nor od found to convert binary to C initializer")
  endif()
endif()

message(STATUS "Generated ${inc_path} from ${bin_path}")

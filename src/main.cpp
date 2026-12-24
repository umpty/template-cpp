#include "template_cpp/greet.hpp"

#include <cstdlib>
#include <iostream>
#include <print>
#include <span>
#include <string_view>

namespace {

constexpr std::string_view usage = R"(usage: template-cpp [--help] [--version] [name]

exit codes: 0 done, 1 failed, 2 wrong usage
example: template-cpp world
)";

int refuse(std::string_view argument) {
  std::print(std::cerr, "template-cpp: unexpected argument {}\n{}", argument, usage);
  return 2;
}

int run(std::span<char* const> arguments) {
  if (arguments.size() > 1) {
    return refuse(arguments.back());
  }
  const std::string_view argument = arguments.empty() ? "world" : arguments.front();
  if (argument == "--help" || argument == "-h") {
    std::print(std::cout, "{}", usage);
  } else if (argument == "--version") {
    std::println(std::cout, "{}", PROGRAM_VERSION);
  } else if (argument.starts_with('-')) {
    return refuse(argument);
  } else {
    std::println(std::cout, "{}", template_cpp::greet(argument));
  }
  std::cout.flush();
  return std::cout.good() ? EXIT_SUCCESS : EXIT_FAILURE;
}

} // namespace

int main(int argc, char* argv[]) {
  const std::span arguments(argv, static_cast<std::size_t>(argc));
  return run(arguments.subspan(arguments.empty() ? 0 : 1));
}

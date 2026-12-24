#include "template_cpp/greet.hpp"

#include <cstdlib>
#include <iostream>
#include <optional>
#include <print>
#include <span>
#include <string_view>

namespace {

constexpr std::string_view program = "template-cpp";
constexpr std::string_view usage = R"(
usage: template-cpp [--help] [--version] [name]

exit codes: 0 done, 1 failed, 2 wrong usage
example: template-cpp world
)";

int refuse(std::string_view argument) {
  std::print(std::cerr, "{}: unexpected argument {}{}", program, argument, usage);
  return 2;
}

int print(std::string_view text) {
  std::println(std::cout, "{}", text);
  std::cout.flush();
  return std::cout.good() ? EXIT_SUCCESS : EXIT_FAILURE;
}

int run(std::span<char* const> arguments) {
  std::optional<std::string_view> name;
  bool options = true;
  for (const std::string_view argument : arguments) {
    if (options && argument == "--") {
      options = false;
    } else if (options && (argument == "--help" || argument == "-h")) {
      return print(usage.substr(1, usage.size() - 2));
    } else if (options && argument == "--version") {
      return print(PROGRAM_VERSION);
    } else if ((options && argument.starts_with('-')) || name) {
      return refuse(argument);
    } else {
      name = argument;
    }
  }
  return print(template_cpp::greet(name.value_or("world")));
}

} // namespace

int main(int argc, char* argv[]) {
  const std::span arguments(argv, static_cast<std::size_t>(argc));
  return run(arguments.subspan(arguments.empty() ? 0 : 1));
}

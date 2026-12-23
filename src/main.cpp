#include "template_cpp/greet.hpp"

#include <cstdlib>
#include <iostream>
#include <print>

int main() {
  std::println(std::cout, "{}", template_cpp::greet("world"));
  std::cout.flush();
  return std::cout.good() ? EXIT_SUCCESS : EXIT_FAILURE;
}

#include "template_cpp/greet.hpp"

#include <format>
#include <string>
#include <string_view>

namespace template_cpp {

std::string greet(std::string_view name) {
  return std::format("hello, {}", name);
}

} // namespace template_cpp

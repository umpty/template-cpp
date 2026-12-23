#pragma once

#include <string>
#include <string_view>

namespace template_cpp {

/// Returns the greeting for `name`.
[[nodiscard]] std::string greet(std::string_view name);

} // namespace template_cpp

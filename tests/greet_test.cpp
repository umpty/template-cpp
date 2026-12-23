#include "template_cpp/greet.hpp"

#include <gtest/gtest.h>

TEST(Greet, GreetsByName) {
  EXPECT_EQ(template_cpp::greet("world"), "hello, world");
}

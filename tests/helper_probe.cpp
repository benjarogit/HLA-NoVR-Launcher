// Test double only. Record each command atomically without touching desktop focus.
#include <cstdlib>
#include <filesystem>
#include <string>

int main(int argc, char **argv) {
    const char *dir = std::getenv("NOVR_TEST_EVENTS");
    if (!dir || !*dir || argc != 2) return 1;
    std::string action = argv[1];
    if (action != "exec" && action != "focusgame" && action != "focuslauncher")
        action = "unexpected";
    for (int i = 0; i < 100; ++i) {
        if (std::filesystem::create_directory(
                std::filesystem::path(dir) / (action + "-" + std::to_string(i))))
            return 0;
    }
    return 1;
}

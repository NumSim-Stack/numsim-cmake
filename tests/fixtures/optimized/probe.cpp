#include <cstddef>

// A loop the compiler vectorizes; the probe is built, never run.
double sum_of_products(double const* a, double const* b, std::size_t n) {
    double s = 0;
    for (std::size_t i = 0; i < n; ++i) s += a[i] * b[i];
    return s;
}

int main() { return 0; }

#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "bookmark.h"

#define HEADER_OFFSET 16u
#define FIRST_TOC_OFFSET 4u
#define TABLE_SIZE 44u

static void put32(uint8_t *p, uint32_t value) {
    p[0] = (uint8_t)value;
    p[1] = (uint8_t)(value >> 8);
    p[2] = (uint8_t)(value >> 16);
    p[3] = (uint8_t)(value >> 24);
}

static size_t make_bookmark(uint8_t *bytes, size_t capacity,
                            uint32_t table_count, int include_key,
                            uint32_t record_type, uint32_t record_len) {
    size_t replacement_offset = FIRST_TOC_OFFSET + (size_t)table_count * TABLE_SIZE;
    size_t replacement_base = HEADER_OFFSET + replacement_offset;
    size_t nested_offset = replacement_offset + 12u;
    size_t nested_base = HEADER_OFFSET + nested_offset;
    size_t total = nested_base + 8u + record_len;
    if (total > capacity) return 0;

    memset(bytes, 0, capacity);
    put32(bytes + 4, (uint32_t)total);
    put32(bytes + 12, HEADER_OFFSET);
    put32(bytes + HEADER_OFFSET, FIRST_TOC_OFFSET);

    for (uint32_t i = 0; i < table_count; i++) {
        size_t base = HEADER_OFFSET + FIRST_TOC_OFFSET + (size_t)i * TABLE_SIZE;
        put32(bytes + base, 12u + 24u);
        put32(bytes + base + 4, 0xfffffffeu);
        put32(bytes + base + 8, 100u + i);
        put32(bytes + base + 12,
              i + 1u < table_count ? FIRST_TOC_OFFSET + (i + 1u) * TABLE_SIZE : 0u);
        put32(bytes + base + 16, 2u);
        put32(bytes + base + 20,
              (i == 0 && include_key) ? 0x2070u : (0x1000u + i));
        put32(bytes + base + 24, (uint32_t)replacement_offset);
        put32(bytes + base + 28, 0u);
        put32(bytes + base + 32, 0x2071u);
        put32(bytes + base + 36, (uint32_t)nested_offset);
        put32(bytes + base + 40, 0u);
    }

    put32(bytes + replacement_base, 4u);
    put32(bytes + replacement_base + 4, 0x0101u);
    memcpy(bytes + replacement_base + 8u, "old!", 4u);

    put32(bytes + nested_base, record_len);
    put32(bytes + nested_base + 4, record_type);
    for (uint32_t i = 0; i < record_len; i++) {
        bytes[nested_base + 8u + i] = (uint8_t)('a' + (i % 26u));
    }
    return total;
}

static int contains_bytes(const uint8_t *haystack, size_t haystack_len,
                          const char *needle) {
    size_t needle_len = strlen(needle);
    if (needle_len > haystack_len) return 0;
    for (size_t i = 0; i <= haystack_len - needle_len; i++) {
        if (memcmp(haystack + i, needle, needle_len) == 0) return 1;
    }
    return 0;
}

static int expect_success(const char *name, const uint8_t *source, size_t source_len) {
    uint8_t *output = NULL;
    size_t output_len = 0;
    if (!bm_replace_fpid(source, source_len, "fp:/audit/test-carrier", &output, &output_len)) {
        fprintf(stderr, "FAIL: %s should succeed\n", name);
        return 1;
    }
    int failed = !output || output_len < HEADER_OFFSET ||
                 !contains_bytes(output, output_len, "fp:/audit/test-carrier");
    if (failed) fprintf(stderr, "FAIL: %s output did not contain replacement FPID\n", name);
    free(output);
    return failed;
}

static int expect_failure(const char *name, const uint8_t *source, size_t source_len) {
    uint8_t *output = (uint8_t *)(uintptr_t)1;
    size_t output_len = 99;
    int result = bm_replace_fpid(source, source_len, "fp:/audit/test-carrier",
                                 &output, &output_len);
    int failed = result || output != NULL || output_len != 0;
    if (failed) {
        fprintf(stderr, "FAIL: %s should fail with cleared outputs\n", name);
        free(output == (uint8_t *)(uintptr_t)1 ? NULL : output);
    }
    return failed;
}

static int run_deterministic_mutation_smoke(void) {
    uint8_t fixture[4096];
    uint8_t mutated[4096];
    uint32_t state = 0x6d2b79f5u;
    int failures = 0;

    for (uint32_t iteration = 0; iteration < 2048u; iteration++) {
        uint32_t table_count = 1u + (iteration % 8u);
        size_t length = make_bookmark(fixture, sizeof(fixture), table_count, 1,
                                      0x0101u, 4u);
        if (!length) {
            fprintf(stderr, "FAIL: mutation fixture construction failed\n");
            return failures + 1;
        }

        memcpy(mutated, fixture, length);
        uint32_t mutations = 1u + (iteration % 6u);
        for (uint32_t i = 0; i < mutations; i++) {
            state = state * 1664525u + 1013904223u;
            size_t offset = (size_t)(state % (uint32_t)length);
            mutated[offset] ^= (uint8_t)(state >> 24);
        }

        uint8_t *output = NULL;
        size_t output_len = 0;
        int result = bm_replace_fpid(mutated, length, "fp:/audit/mutation-smoke",
                                     &output, &output_len);
        if (result) {
            if (!output || !output_len) {
                fprintf(stderr, "FAIL: mutation iteration %u returned invalid success output\n",
                        iteration);
                failures++;
            }
            free(output);
        } else if (output != NULL || output_len != 0) {
            fprintf(stderr, "FAIL: mutation iteration %u left failure outputs populated\n",
                    iteration);
            free(output);
            failures++;
        }

        state = state * 1664525u + 1013904223u;
        size_t truncated_length = (size_t)(state % (uint32_t)(length + 1u));
        output = NULL;
        output_len = 0;
        result = bm_replace_fpid(fixture, truncated_length, "fp:/audit/truncated-smoke",
                                 &output, &output_len);
        if (result) {
            if (!output || !output_len) {
                fprintf(stderr, "FAIL: truncated iteration %u returned invalid success output\n",
                        iteration);
                failures++;
            }
            free(output);
        } else if (output != NULL || output_len != 0) {
            fprintf(stderr, "FAIL: truncated iteration %u left failure outputs populated\n",
                    iteration);
            free(output);
            failures++;
        }
    }

    return failures;
}

/* CI regression suite for the real bookmark.m implementation. */
int main(void) {
    uint8_t fixture[4096];
    int failures = 0;

    size_t n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    failures += expect_success("single-table valid bookmark", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 8, 1, 0x0101u, 4u);
    failures += expect_success("eight linked tables", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 9, 1, 0x0101u, 4u);
    failures += expect_failure("nine linked tables are rejected", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 1, 0, 0x0101u, 4u);
    failures += expect_failure("missing replacement key", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    put32(fixture + HEADER_OFFSET + FIRST_TOC_OFFSET + 16u, 257u);
    failures += expect_failure("table entry count over limit", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    failures += expect_failure("truncated table", fixture, HEADER_OFFSET + FIRST_TOC_OFFSET + 30u);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0601u, 0u);
    failures += expect_success("empty nested record", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0601u, 3u);
    failures += expect_failure("misaligned nested record payload", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    failures += expect_failure("short header", fixture, 15u);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    put32(fixture + 12u, 0xffffffffu);
    failures += expect_failure("header offset outside input", fixture, n);


    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    put32(fixture + HEADER_OFFSET + FIRST_TOC_OFFSET + 12u, FIRST_TOC_OFFSET);
    failures += expect_failure("cyclic table-of-contents chain", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 1, 1, 0x0101u, 4u);
    put32(fixture + HEADER_OFFSET, 0xfffffff0u);
    failures += expect_failure("table-of-contents offset outside input", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 2, 1, 0x0101u, 4u);
    {
        size_t table_base = HEADER_OFFSET + FIRST_TOC_OFFSET;
        put32(fixture + table_base + 20u + 12u + 4u, 0xfffffff0u);
    }
    failures += expect_failure("record offset outside input", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 2, 1, 0x0601u, 4u);
    {
        size_t table_base = HEADER_OFFSET + FIRST_TOC_OFFSET;
        size_t nested_offset = FIRST_TOC_OFFSET + 2u * TABLE_SIZE + 12u;
        size_t nested_base = HEADER_OFFSET + nested_offset;
        put32(fixture + table_base + 20u + 12u + 4u, (uint32_t)nested_offset);
        put32(fixture + nested_base + 8u, (uint32_t)nested_offset);
    }
    failures += expect_failure("cyclic nested record reference", fixture, n);

    n = make_bookmark(fixture, sizeof(fixture), 2, 1, 0x0101u, 4u);
    {
        size_t table_base = HEADER_OFFSET + FIRST_TOC_OFFSET;
        size_t nested_offset = FIRST_TOC_OFFSET + 2u * TABLE_SIZE + 12u;
        size_t nested_base = HEADER_OFFSET + nested_offset;
        put32(fixture + table_base + 20u + 12u + 4u, (uint32_t)nested_offset);
        put32(fixture + nested_base, 0xffffffffu);
    }
    failures += expect_failure("nested record length exceeds input", fixture, n);

    failures += run_deterministic_mutation_smoke();

    if (failures) {
        fprintf(stderr, "%d parser test(s) failed\n", failures);
        return 1;
    }

    puts("All bookmark parser tests passed.");
    return 0;
}

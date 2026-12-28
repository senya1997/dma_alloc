#include <inttypes.h>
#include <string.h>

#include "application.h"
#include "dma_alloc_platform.h"
#include "dpi_control.h"
#include "mem_configs.h"
#include "test_check.h"

#define DMA_MAX_BUFFER_NUM 3U
#define DMA_REGION_NUM 2U
#define DMA_METADATA_NUM (2U * DMA_MAX_BUFFER_NUM + DMA_REGION_NUM)
#define ACTIVE_NUM 3U
#define CH0_BUFFER_NUM 2U
#define BUF_SIZE 1024U

_Static_assert(DMA_MAX_BUFFER_NUM >= ACTIVE_NUM && DMA_MAX_BUFFER_NUM >= CH0_BUFFER_NUM,
               "Пул должен покрывать оба этапа проверки");

#define CHECK_DMA(call) do { \
    uint32_t dma_status = (call); \
    if (dma_status != DMA_ALLOC_OK) { \
        fprintf(stderr, "%s:%d: %s status=%" PRIu32 "\n", __FILE__, __LINE__, #call, dma_status); \
        return dma_status; \
    } \
} while (0)

static uint8_t pattern(uint32_t channel, uint32_t offset) {
    return (uint8_t)(channel * 37U + offset + offset / 256U);
}

static uint32_t test_ch0_buffers(uint64_t first_dma) {
    uint64_t dma[CH0_BUFFER_NUM];
    uint8_t *buffers_ptr[CH0_BUFFER_NUM];
    uint64_t cpu;

    for (uint32_t buf_ind = 0; buf_ind < CH0_BUFFER_NUM; ++buf_ind) {
        CHECK_DMA(dma_platform_calloc(DMA_PS_DDR, BUF_SIZE, 4, &dma[buf_ind], &cpu));
        CHECK_DMA(dma_get_host_ptr(dma[buf_ind], BUF_SIZE, &buffers_ptr[buf_ind]));
        for (uint32_t ind = 0; ind < BUF_SIZE; ++ind) {
            CHECK(buffers_ptr[buf_ind][ind] == 0U);
        }
    }
    CHECK(dma[0] == first_dma);
    CHECK(dma[0] != dma[1]);

    for (uint32_t buf_ind = 0; buf_ind < CH0_BUFFER_NUM; ++buf_ind) {
        for (uint32_t ind = 0; ind < BUF_SIZE; ++ind) {
            buffers_ptr[buf_ind][ind] = pattern(0, ind);
        }
        CHECK(sim_dma_submit(0, dma[buf_ind], BUF_SIZE) == 0);
        CHECK(sim_dma_wait(0, 512U) == 0);

        // Обработанные буферы сохраняют результат, остальные ещё заполнены нулями.
        for (uint32_t check_ind = 0; check_ind < CH0_BUFFER_NUM; ++check_ind) {
            for (uint32_t ind = 0; ind < BUF_SIZE; ++ind) {
                uint8_t expected = (check_ind <= buf_ind) ? (uint8_t)~pattern(0, ind) : 0U;
                CHECK(buffers_ptr[check_ind][ind] == expected);
            }
        }
    }
    for (uint32_t buf_ind = 0; buf_ind < CH0_BUFFER_NUM; ++buf_ind) {
        CHECK_DMA(dma_platform_free(dma[buf_ind]));
    }
    return 0;
}

static uint32_t run_negative_test(const char *scenario_ptr, uint64_t dma) {
    if (strcmp(scenario_ptr, "after_free") == 0) {
        CHECK_DMA(dma_platform_free(dma));
    } else if (strcmp(scenario_ptr, "cross_boundary") == 0) {
        dma += BUF_SIZE - 1U;
    } else if (strcmp(scenario_ptr, "invalid_size") == 0) {
        return sim_dma_submit(0, dma, 3);
    } else if (strcmp(scenario_ptr, "busy") == 0) {
        CHECK(sim_dma_submit(0, dma, BUF_SIZE) == 0);
        return sim_dma_submit(0, dma, BUF_SIZE);
    } else if (strcmp(scenario_ptr, "timeout") == 0) {
        CHECK(sim_dma_submit(0, dma, BUF_SIZE) == 0);
        return sim_dma_wait(0, 1);
    } else {
        fprintf(stderr, "Unknown DMA_SIM_CASE=%s\n", scenario_ptr);
        return 1;
    }
    CHECK(sim_dma_submit(0, dma, 4) == 0);
    return sim_dma_wait(0, 2);
}

uint32_t application_main(void) {
    const uint8_t types[ACTIVE_NUM] = { DMA_PS_DDR, DMA_PS_DDR, DMA_PL_DDR };
    const uint32_t align[ACTIVE_NUM] = { 4, 16, 8 };
    uint64_t dma[ACTIVE_NUM];
    uint64_t cpu;
    uint8_t *buffers_ptr[ACTIVE_NUM];
    uint32_t state;

    CHECK(dma_region_num == DMA_REGION_NUM);
    CHECK_DMA(dma_alloc_platform_init(dma_regions, dma_region_num, DMA_METADATA_NUM));
    for (uint32_t ch = 0; ch < ACTIVE_NUM; ++ch) {
        CHECK_DMA(dma_platform_calloc(types[ch], BUF_SIZE, align[ch], &dma[ch], &cpu));
        CHECK((dma[ch] % align[ch]) == 0U);
        CHECK_DMA(dma_get_host_ptr(dma[ch], BUF_SIZE, &buffers_ptr[ch]));
        for (uint32_t ind = 0; ind < BUF_SIZE; ++ind) {
            CHECK(buffers_ptr[ch][ind] == 0U);
            buffers_ptr[ch][ind] = pattern(ch, ind);
        }
    }

    const char *scenario_ptr = getenv("DMA_SIM_CASE");
    if ((scenario_ptr != NULL) && (scenario_ptr[0] != '\0')) {
        return run_negative_test(scenario_ptr, dma[0]);
    }

    for (uint32_t ch = 0; ch < ACTIVE_NUM; ++ch) {
        CHECK(sim_dma_get_status(ch, &state) == 0);
        CHECK(state == SIM_DMA_IDLE);
        CHECK(sim_dma_submit(ch, dma[ch], BUF_SIZE) == 0);
    }

    CHECK(sim_dma_wait(0, 512U) == 0);
    for (uint32_t ch = 0; ch < ACTIVE_NUM; ++ch) {
        CHECK(sim_dma_wait(ch, 0) == 0);
        CHECK(sim_dma_get_status(ch, &state) == 0);
        CHECK(state == SIM_DMA_DONE);
        for (uint32_t ind = 0; ind < BUF_SIZE; ++ind) {
            uint8_t expected = (uint8_t)~pattern(ch, ind);
            CHECK(buffers_ptr[ch][ind] == expected);
        }
        CHECK_DMA(dma_platform_free(dma[ch]));
    }

    return test_ch0_buffers(dma[0]);
}

#ifndef DMA_ALLOC_H
#define DMA_ALLOC_H

#include <stdint.h>

typedef enum {
    DMA_PS_DDR = 1,
    DMA_PL_DDR = 2
} dma_region_type_e;

typedef enum {
    DMA_ALLOC_OK = 0,
    DMA_ALLOC_ERR_ARGUMENT = 1,
    DMA_ALLOC_ERR_STATE = 2,
    DMA_ALLOC_ERR_MEMORY = 3,
    DMA_ALLOC_ERR_NO_RANGE = 4,
    DMA_ALLOC_ERR_NO_METADATA = 5,
    DMA_ALLOC_ERR_UNKNOWN_ADDRESS = 6,
    DMA_ALLOC_ERR_NO_REGION = 7
} dma_alloc_status_e;

typedef struct {
    uint8_t region_type;
    uint64_t size;
    uint64_t cpu_base;
    uint64_t dma_base;
} dma_region_cfg_t;

// Конфигурация копируется. До вызова проверьте, что число регионов от 1 до UINT8_MAX.
// На каждый регион нужна как минимум одна запись.
// После успеха экземпляр действует до конца работы приложения.
uint32_t dma_alloc_init(const dma_region_cfg_t *region_cfg_ptr,
                        uint8_t region_num, uint32_t metadata_num);

// Выравнивание в байтах относится к DMA-адресу. При ошибке оба результата сохраняются.
uint32_t dma_alloc(uint8_t region_type, uint32_t buf_size, uint32_t dma_addr_align,
                   uint64_t *dma_ptr, uint64_t *cpu_ptr);

// Вызывается после завершения работы CPU и DMA с буфером.
uint32_t dma_free(uint64_t dma_addr);

#endif // DMA_ALLOC_H

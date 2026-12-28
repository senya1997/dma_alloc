#include "application.h"
#include "sim_control.h"

int dpi_application(unsigned int *status) {
    *status = application_main();
    // Код возврата задачи DPI зарезервирован для disable.
    return 0;
}

#include <stdint.h>
void kmain(void) {
    volatile uint16_t *vga = (volatile uint16_t *)0xB8000;
    const char *msg = "BARE-METAL KERNEL ONLINE [RING 0]";
    uint16_t color = 0x0A00;
    for (int i = 0; i < 80 * 25; i++) { vga[i] = (uint16_t)' ' | color; }
    for (int i = 0; msg[i] != '\0'; i++) { vga[i] = (uint16_t)msg[i] | color; }
}

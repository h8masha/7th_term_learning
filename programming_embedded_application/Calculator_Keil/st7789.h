#ifndef ST7789_H
#define ST7789_H
#include <stdint.h>
#include "stm32f10x.h"
#define ST7789_RST_PORT GPIOA
#define ST7789_RST_PIN  (1u << 3)
#define ST7789_DC_PORT  GPIOA
#define ST7789_DC_PIN   (1u << 2)
#define ST7789_CS_PORT  GPIOA
#define ST7789_CS_PIN   (1u << 4)
#define ST7789_WIDTH 320
#define ST7789_HEIGHT 240
#define BLACK 0x0000
#define WHITE 0xFFFF
#define RED 0xF800
#define GREEN 0x07E0
#define BLUE 0x001F
#define YELLOW 0xFFE0
#define GRAY 0x8410
#define DARKGRAY 0x4208
#ifdef __cplusplus
extern "C" {
#endif
void ST7789_Init(void);
void ST7789_WriteCommand(uint8_t cmd);
void ST7789_WriteData(uint8_t data);
void ST7789_Fill(uint16_t color);
void ST7789_DrawPixel(uint16_t x, uint16_t y, uint16_t color);
void ST7789_Fill_Area(uint16_t x, uint16_t y, uint16_t w, uint16_t h, uint16_t color);
void ST7789_DrawRect(uint16_t x, uint16_t y, uint16_t w, uint16_t h, uint16_t color);
void ST7789_DrawString(uint16_t x, uint16_t y, const char *str, uint16_t color, uint16_t bg_color);
#ifdef __cplusplus
}
#endif
#endif

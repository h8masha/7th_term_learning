#include "st7789.h"
#include <stdint.h>

extern const uint8_t ascii[96][5]; // Из fonts.c

// Задержка (примерная)
void delay_ms(uint32_t ms) {
    for (volatile uint32_t i = 0; i < ms * 8000; i++) {
        __asm("nop");
    }
}

void SPI_SendByte(uint8_t data) {
    while (!(SPI1->SR & SPI_SR_TXE));
    SPI1->DR = data;
    while (SPI1->SR & SPI_SR_BSY);
}

// Управление CS и DC для команд
void ST7789_WriteCommand(uint8_t cmd) {
    ST7789_CS_PORT->BRR = ST7789_CS_PIN;
    ST7789_DC_PORT->BRR = ST7789_DC_PIN; // DC = 0 для команды
    SPI_SendByte(cmd);
    ST7789_CS_PORT->BSRR = ST7789_CS_PIN;
}

// Управление CS и DC для данных
void ST7789_WriteData(uint8_t data) {
    ST7789_CS_PORT->BRR = ST7789_CS_PIN;
    ST7789_DC_PORT->BSRR = ST7789_DC_PIN; // DC = 1 для данных
    SPI_SendByte(data);
    ST7789_CS_PORT->BSRR = ST7789_CS_PIN;
}

void ST7789_Init(void) {
    // 1. Тактирование портов и SPI1
    RCC->APB2ENR |= RCC_APB2ENR_IOPAEN | RCC_APB2ENR_SPI1EN;

    // 2. Настройка пинов
    // PA5 (SCK), PA7 (MOSI) -> Alternate Function Push-Pull, 50MHz (0xB)
    // PA2 (DC), PA3 (RST), PA4 (CS) -> General Purpose Output Push-Pull, 2MHz (0x2)
    GPIOA->CRL &= ~(GPIO_CRL_MODE5 | GPIO_CRL_CNF5 | GPIO_CRL_MODE7 | GPIO_CRL_CNF7 |
                    GPIO_CRL_MODE4 | GPIO_CRL_CNF4 | GPIO_CRL_MODE2 | GPIO_CRL_CNF2 |
                    GPIO_CRL_MODE3 | GPIO_CRL_CNF3);

    // SCK (PA5) и MOSI (PA7): 0xB = 1011 (AF PP, 50MHz)
    GPIOA->CRL |= (0xB << 20) | (0xBu << 28);
    // Управляющие пины: 0x2 = 0010 (Output PP, 2MHz)
    GPIOA->CRL |= (0x2 << 8) | (0x2 << 12) | (0x2 << 16);

    // 3. Настройка SPI1
    // Master, Software Slave Management, Mode 3 (CPOL=1, CPHA=1)
    // Скорость: 72MHz / 64 = 1.125 MHz (BR=101)
    SPI1->CR1 = SPI_CR1_MSTR | SPI_CR1_SSM | SPI_CR1_SSI |
                SPI_CR1_BR_2 | SPI_CR1_BR_1 |
                SPI_CR1_CPOL | SPI_CR1_CPHA;
    SPI1->CR2 = 0; // 8-bit
    SPI1->CR1 |= SPI_CR1_SPE; // Enable SPI

    // 4. Аппаратный сброс дисплея
    ST7789_RST_PORT->BSRR = ST7789_RST_PIN; // RST = 1
    delay_ms(10);
    ST7789_RST_PORT->BRR = ST7789_RST_PIN;  // RST = 0
    delay_ms(50);
    ST7789_RST_PORT->BSRR = ST7789_RST_PIN; // RST = 1
    delay_ms(120);

    // 5. Инициализация ST7789
    ST7789_WriteCommand(0x01); // SWRESET
    delay_ms(150);
    ST7789_WriteCommand(0x11); // SLPOUT
    delay_ms(120);

    ST7789_WriteCommand(0x3A); // COLMOD: 16-bit color
    ST7789_WriteData(0x55);

    ST7789_WriteCommand(0x36); // MADCTL
    ST7789_WriteData(0x60);    // Landscape 320x240

    // Настройки питания (стандартные для ST7789)
    ST7789_WriteCommand(0xB2); // PORCTRL
    ST7789_WriteData(0x0C); ST7789_WriteData(0x0C); ST7789_WriteData(0x00); ST7789_WriteData(0x33); ST7789_WriteData(0x33);
    ST7789_WriteCommand(0xB7); // GCTRL
    ST7789_WriteData(0x35);
    ST7789_WriteCommand(0xBB); // VCOMS
    ST7789_WriteData(0x19);
    ST7789_WriteCommand(0xC0); // LCMCTRL
    ST7789_WriteData(0x2C);
    ST7789_WriteCommand(0xC2); // VDVVRHEN
    ST7789_WriteData(0x01);
    ST7789_WriteCommand(0xC3); // VRHS
    ST7789_WriteData(0x12);
    ST7789_WriteCommand(0xC4); // VDVS
    ST7789_WriteData(0x20);
    ST7789_WriteCommand(0xC6); // FRCTRL2
    ST7789_WriteData(0x0F);
    ST7789_WriteCommand(0xD0); // PWCTRL1
    ST7789_WriteData(0xA4); ST7789_WriteData(0xA1);

    ST7789_WriteCommand(0x21); // INVON (Инверсия цветов - часто нужна для IPS)
    ST7789_WriteCommand(0x13); // NORON
    ST7789_WriteCommand(0x29); // DISPON
    delay_ms(20);
}

void ST7789_Fill(uint16_t color) {
    ST7789_Fill_Area(0, 0, ST7789_WIDTH, ST7789_HEIGHT, color);
}

void ST7789_Fill_Area(uint16_t x, uint16_t y, uint16_t w, uint16_t h, uint16_t color) {
    // Установка окна
    ST7789_WriteCommand(0x2A);
    ST7789_WriteData(x >> 8); ST7789_WriteData(x & 0xFF);
    ST7789_WriteData((x + w - 1) >> 8); ST7789_WriteData((x + w - 1) & 0xFF);

    ST7789_WriteCommand(0x2B);
    ST7789_WriteData(y >> 8); ST7789_WriteData(y & 0xFF);
    ST7789_WriteData((y + h - 1) >> 8); ST7789_WriteData((y + h - 1) & 0xFF);

    ST7789_WriteCommand(0x2C); // Начало записи RAM

    uint32_t i = w * h;
    uint8_t hi = color >> 8;
    uint8_t lo = color & 0xFF;

    ST7789_CS_PORT->BRR = ST7789_CS_PIN;
    ST7789_DC_PORT->BSRR = ST7789_DC_PIN;
    while(i--) {
        SPI_SendByte(hi);
        SPI_SendByte(lo);
    }
    ST7789_CS_PORT->BSRR = ST7789_CS_PIN;
}

void ST7789_DrawPixel(uint16_t x, uint16_t y, uint16_t color) {
    if (x >= ST7789_WIDTH || y >= ST7789_HEIGHT) return;
    ST7789_Fill_Area(x, y, 1, 1, color);
}

// Рисование рамки (для клавиатуры)
void ST7789_DrawRect(uint16_t x, uint16_t y, uint16_t w, uint16_t h, uint16_t color) {
    // Верхняя и нижняя линии
    ST7789_Fill_Area(x, y, w, 1, color);
    ST7789_Fill_Area(x, y + h - 1, w, 1, color);
    // Левая и правая линии
    ST7789_Fill_Area(x, y, 1, h, color);
    ST7789_Fill_Area(x + w - 1, y, 1, h, color);
}

// Вывод строки с фоном
void ST7789_DrawString(uint16_t x, uint16_t y, const char *str, uint16_t color, uint16_t bg_color) {
    while (*str) {
        char c = *str++;
        if (c < 32 || c > 127) c = '?';

        ST7789_Fill_Area(x, y, 5, 8, bg_color); // Очищаем место под символ

        for (int col = 0; col < 5; col++) {
            uint8_t line = ascii[c - 32][col];
            for (int row = 0; row < 8; row++) {
                if (line & (1 << row)) {
                    ST7789_DrawPixel(x + col, y + row, color);
                }
            }
        }
        x += 6;
    }
}
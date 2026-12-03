#include "keypad.h"

// Карта символов клавиатуры (соответствует схеме из ТЗ)
const char keypad_map[4][4] = {
    {'7', '8', '9', '+'},
    {'4', '5', '6', '-'},
    {'1', '2', '3', '*'},
    {'0', '.', '=', '/'}
};

void Keypad_Init(void) {
    // Тактирование порта B
    RCC->APB2ENR |= RCC_APB2ENR_IOPBEN;

    // Строки (R1-R4): PB0, PB1, PB10, PB11. Настройка как Output Push-Pull, 2MHz
    GPIOB->CRL &= ~(GPIO_CRL_MODE0 | GPIO_CRL_CNF0 | GPIO_CRL_MODE1 | GPIO_CRL_CNF1);
    GPIOB->CRL |= (0x2 << 0) | (0x2 << 4);

    GPIOB->CRH &= ~(GPIO_CRH_MODE10 | GPIO_CRH_CNF10 | GPIO_CRH_MODE11 | GPIO_CRH_CNF11);
    GPIOB->CRH |= (0x2 << 8) | (0x2 << 12);

    // Столбцы (C1-C4): PB12, PB13, PB14, PB15. Настройка как Input Pull-Up
    // CNF=10 (Pull-up), MODE=00 (Input)
    GPIOB->CRH &= ~(GPIO_CRH_MODE12 | GPIO_CRH_CNF12 | GPIO_CRH_MODE13 | GPIO_CRH_CNF13 |
                    GPIO_CRH_MODE14 | GPIO_CRH_CNF14 | GPIO_CRH_MODE15 | GPIO_CRH_CNF15);
    GPIOB->CRH |= (GPIO_CRH_CNF12_1 | GPIO_CRH_CNF13_1 | GPIO_CRH_CNF14_1 | GPIO_CRH_CNF15_1);

    // Включаем подтяжку (ODR=1)
    GPIOB->ODR |= (1 << 12) | (1 << 13) | (1 << 14) | (1 << 15);

    // Все строки в HIGH
    GPIOB->ODR |= (1 << 0) | (1 << 1) | (1 << 10) | (1 << 11);
}

char Keypad_Scan(void) {
    uint16_t rows[] = { (1<<0), (1<<1), (1<<10), (1<<11) }; // PB0, PB1, PB10, PB11
    uint16_t cols[] = { (1<<12), (1<<13), (1<<14), (1<<15) }; // PB12..PB15

    for (int i = 0; i < 4; i++) {
        // 1. Устанавливаем текущую строку в 0
        GPIOB->BRR = rows[i];

        // 2. Задержка на установление уровня
        for(volatile int d=0; d<50; d++);

        // 3. Проверяем столбцы
        for (int j = 0; j < 4; j++) {
            if (!(GPIOB->IDR & cols[j])) { // Если 0 - кнопка нажата
                // 4. Возвращаем строку в 1
                GPIOB->BSRR = rows[i];

                // Антидребезг: ждем отпускания кнопки
                while(!(GPIOB->IDR & cols[j]));
                for(volatile int d=0; d<10000; d++); // Задержка после отпускания

                return keypad_map[i][j];
            }
        }
        // 5. Возвращаем строку в 1
        GPIOB->BSRR = rows[i];
    }
    return 0;
}
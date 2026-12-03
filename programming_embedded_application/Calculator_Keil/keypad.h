#ifndef KEYPAD_H
#define KEYPAD_H

#include "stm32f10x.h"

#ifdef __cplusplus
extern "C" {
#endif

void Keypad_Init(void);
char Keypad_Scan(void); // Возвращает символ нажатой кнопки или 0

#ifdef __cplusplus
}
#endif

#endif
#include "stm32f10x.h"
#include "st7789.h"
#include "keypad.h"
#include <float.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

enum { LIMIT = 32, COUNT = 5, PAGE_SIZE = 1024 };
static const uint32_t pages[] = {0x0800F800u, 0x0800FC00u};
static const uint32_t magic = 0x43414C32u;
static const uint32_t errors = FLASH_SR_PGERR | FLASH_SR_WRPRTERR;
extern "C" const char keypad_map[4][4];

static volatile uint32_t ms;
extern "C" void SysTick_Handler(void) { ++ms; }

struct Entry {
    char expression[33];
    char result[17];
};
struct Image {
    uint32_t marker;
    uint32_t sequence;
    uint32_t checksum;
    uint8_t count;
    uint8_t next;
    Entry entries[COUNT];
};
typedef char ImageFits[(sizeof(Image) <= PAGE_SIZE) ? 1 : -1];

static Image history;
static int active = -1;
static bool ramOnly;
static char input[LIMIT + 1];
static unsigned length;

static uint32_t checksum(const Image &image)
{
    uint32_t hash = 2166136261u ^ image.sequence;
    const unsigned char *bytes = reinterpret_cast<const unsigned char *>(&image) + offsetof(Image, count);
    const size_t size = sizeof image.count + sizeof image.next + sizeof image.entries;
    for (size_t i = 0; i < size; ++i)
        hash = (hash ^ bytes[i]) * 16777619u;
    return hash;
}

static bool blank(uint32_t address)
{
    const volatile uint16_t *data =
        reinterpret_cast<const volatile uint16_t *>(address);
    for (unsigned i = 0; i < PAGE_SIZE / 2; ++i)
        if (data[i] != 0xFFFFu)
            return false;
    return true;
}

static Image readImage(unsigned page)
{
    Image image;
    unsigned char *dest = reinterpret_cast<unsigned char *>(&image);
    const volatile unsigned char *src =
        reinterpret_cast<const volatile unsigned char *>(pages[page]);
    for (unsigned i = 0; i < sizeof image; ++i)
        dest[i] = src[i];
    return image;
}

static bool valid(const Image &image)
{
    if (image.marker != magic || image.checksum != checksum(image) ||
        image.count > COUNT || image.next >= COUNT)
        return false;
    for (unsigned i = 0; i < COUNT; ++i) {
        if (!memchr(image.entries[i].expression, 0, 33) ||
            !memchr(image.entries[i].result, 0, 17))
            return false;
    }
    return true;
}

static void loadHistory()
{
    for (unsigned i = 0; i < 2; ++i) {
        const Image copy = readImage(i);
        const uint32_t difference = copy.sequence - history.sequence;
        if (valid(copy) && (active < 0 || (difference && difference < 0x80000000u))) {
            history = copy;
            active = i;
        }
    }
    ramOnly = active < 0 && (!blank(pages[0]) || !blank(pages[1]));
}

static bool finished()
{
    while (FLASH->SR & FLASH_SR_BSY) {}
    return !(FLASH->SR & errors);
}

static bool writeHalfword(uint32_t address, uint16_t value)
{
    if (value == 0xFFFFu)
        return true;
    volatile uint16_t *word = reinterpret_cast<volatile uint16_t *>(address);
    *word = value;
    return finished() && *word == value;
}

static bool saveHistory()
{
    const unsigned page = active == 0 ? 1 : 0;
    const uint32_t address = pages[page];
    Image copy = history;
    copy.marker = magic;
    ++copy.sequence;
    copy.checksum = checksum(copy);

    finished();
    if (FLASH->CR & FLASH_CR_LOCK) {
        FLASH->KEYR = 0x45670123u;
        FLASH->KEYR = 0xCDEF89ABu;
    }
    if (FLASH->CR & FLASH_CR_LOCK)
        return false;

    FLASH->SR = errors | FLASH_SR_EOP;
    FLASH->CR |= FLASH_CR_PER;
    FLASH->AR = address;
    FLASH->CR |= FLASH_CR_STRT;
    bool ok = finished();
    FLASH->CR &= ~FLASH_CR_PER;
    ok = ok && blank(address);

    FLASH->CR |= FLASH_CR_PG;
    const unsigned char *bytes = reinterpret_cast<const unsigned char *>(&copy);
    const unsigned used = 3 * sizeof(uint32_t) + 2 + sizeof copy.entries;
    for (unsigned i = sizeof copy.marker; ok && i < used; i += 2)
        ok = writeHalfword(address + i, bytes[i] | (uint16_t(bytes[i + 1]) << 8));
    // Commit marker comes last. The other page keeps the previous snapshot.
    if (ok)
        ok = writeHalfword(address, uint16_t(magic));
    if (ok)
        ok = writeHalfword(address + 2, uint16_t(magic >> 16));
    FLASH->CR &= ~FLASH_CR_PG;
    FLASH->SR = errors | FLASH_SR_EOP;
    FLASH->CR |= FLASH_CR_LOCK;

    const Image written = readImage(page);
    if (!ok || !valid(written) || written.sequence != copy.sequence ||
        written.checksum != copy.checksum)
        return false;

    history = copy;
    active = page;
    return true;
}

enum Status { OK, SYNTAX, DIV_ZERO, OVERFLOW };

static bool digit(char c) { return c >= '0' && c <= '9'; }

static bool number(const char *&p, double &value)
{
    if (!digit(*p))
        return false;
    value = 0;
    while (digit(*p))
        value = value * 10 + (*p++ - '0');
    if (*p != '.')
        return true;

    ++p;
    if (!digit(*p))
        return false;
    double place = 0.1;
    while (digit(*p)) {
        value += (*p++ - '0') * place;
        place *= 0.1;
    }
    return true;
}

static bool inRange(double value)
{
    return value >= -FLT_MAX && value <= FLT_MAX;
}

static Status calculate(const char *p, float &result)
{
    double operands[LIMIT / 2 + 1];
    char operators[LIMIT / 2];
    unsigned count = 0;
    if (!number(p, operands[0]))
        return SYNTAX;
    while (*p) {
        const char op = *p++;
        if (op != '+' && op != '-' && op != '*' && op != '/')
            return SYNTAX;
        if (count == sizeof operators)
            return SYNTAX;
        operators[count] = op;
        ++count;
        if (!number(p, operands[count]))
            return SYNTAX;
    }

    double sum = 0;
    double term = operands[0];
    for (unsigned i = 0; i < count; ++i) {
        const double value = operands[i + 1];
        switch (operators[i]) {
        case '*': term *= value; break;
        case '/':
            if (value == 0)
                return DIV_ZERO;
            term /= value;
            break;
        case '+': sum += term; term = value; break;
        case '-': sum += term; term = -value; break;
        }
        if (!inRange(sum) || !inRange(term))
            return OVERFLOW;
    }
    if (!inRange(sum + term))
        return OVERFLOW;
    result = static_cast<float>(sum + term);
    return OK;
}

static void formatResult(char *out, float value)
{
    if (value > -0.00005f && value < 0.00005f)
        value = 0;
    if (value >= 1.0e9f || value <= -1.0e9f) {
        snprintf(out, 17, "%.4e", static_cast<double>(value));
        return;
    }
    snprintf(out, 17, "%.4f", static_cast<double>(value));
    char *end = out + strlen(out);
    while (end > out && end[-1] == '0')
        --end;
    if (end > out && end[-1] == '.')
        --end;
    *end = 0;
}

static const uint16_t rows[] = {1u, 2u, 1u << 10, 1u << 11};
static const uint32_t rowMask = 0x0C03u;
static const uint32_t colMask = 0xF000u;
static const char badKey = '!';

static void initKeys()
{
    Keypad_Init();
    GPIOB->BSRR = rowMask;
    GPIOB->CRL |= (1u << 2) | (1u << 6);
    GPIOB->CRH |= (1u << 10) | (1u << 14);
}

static void settle()
{
    for (volatile unsigned i = 0; i < 80; ++i) {}
}

static char scan()
{
    GPIOB->BSRR = rowMask;
    settle();
    if ((GPIOB->IDR & colMask) != colMask)
        return badKey;

    char found = 0;
    for (unsigned r = 0; r < 4; ++r) {
        GPIOB->BRR = rows[r];
        settle();
        const uint32_t levels = GPIOB->IDR;
        GPIOB->BSRR = rows[r];
        for (unsigned c = 0; c < 4; ++c) {
            if (levels & (1u << (12 + c)))
                continue;
            if (found)
                return badKey;
            found = keypad_map[r][c];
        }
    }
    return found;
}

static void drawKey(char key, bool held)
{
    for (unsigned r = 0; r < 4; ++r) {
        for (unsigned c = 0; c < 4; ++c) {
            if (keypad_map[r][c] != key)
                continue;
            const uint16_t x = 6 + 50 * c;
            const uint16_t y = 77 + 39 * r;
            const uint16_t bg = held ? WHITE : BLACK;
            const char label[] = {key, 0};
            ST7789_Fill_Area(x + 1, y + 1, 44, 28, bg);
            ST7789_DrawString(x + 20, y + 11, label, held ? BLACK : WHITE, bg);
            return;
        }
    }
}

static void drawInput()
{
    ST7789_Fill_Area(7, 24, 195, 8, BLACK);
    ST7789_DrawString(7, 24, input, GREEN, BLACK);
}

static const char *memoryWarning() { return ramOnly ? "Flash Error - RAM only" : ""; }
static bool noticeTimed;
static uint32_t noticeAt;

static void notice(const char *message, bool timed = false)
{
    noticeTimed = timed;
    noticeAt = ms;
    ST7789_Fill_Area(7, 42, 195, 8, BLACK);
    ST7789_DrawString(7, 42, message, YELLOW, BLACK);
}

static void drawHistory()
{
    ST7789_Fill_Area(213, 23, 100, 210, BLACK);
    if (!history.count) {
        ST7789_DrawString(214, 25, "History is empty", WHITE, BLACK);
        return;
    }
    for (unsigned i = 0; i < history.count; ++i) {
        const unsigned index = (history.next + COUNT - history.count + i) % COUNT;
        const Entry &entry = history.entries[index];
        const uint16_t y = 25 + 41 * i;
        char first[17];
        strncpy(first, entry.expression, 16);
        first[16] = 0;
        ST7789_DrawString(214, y, first, WHITE, BLACK);
        if (strlen(entry.expression) > 16)
            ST7789_DrawString(214, y + 9, entry.expression + 16, WHITE, BLACK);
        ST7789_DrawString(214, y + 20, entry.result, GREEN, BLACK);
    }
}

static void drawScreen()
{
    ST7789_Fill(BLACK);
    ST7789_DrawRect(3, 4, 203, 61, WHITE);
    ST7789_DrawRect(210, 4, 106, 232, WHITE);
    ST7789_DrawString(7, 9, "INPUT", WHITE, BLACK);
    ST7789_DrawString(214, 9, "HISTORY", WHITE, BLACK);
    for (unsigned r = 0; r < 4; ++r) {
        for (unsigned c = 0; c < 4; ++c) {
            ST7789_DrawRect(6 + 50 * c, 77 + 39 * r, 46, 30, GRAY);
            drawKey(keypad_map[r][c], false);
        }
    }
    drawHistory();
    notice(memoryWarning());
}

static void equals(bool held)
{
    if (held && length == 0) {
        history.count = history.next = 0;
        memset(history.entries, 0, sizeof history.entries);
        if (!ramOnly && !saveHistory())
            ramOnly = true;
        drawHistory();
        notice(ramOnly ? memoryWarning() : "History cleared");
        return;
    }

    float result;
    const Status status = calculate(input, result);
    if (status == OK) {
        Entry &entry = history.entries[history.next];
        strcpy(entry.expression, input);
        formatResult(entry.result, result);
        history.next = (history.next + 1u) % COUNT;
        if (history.count < COUNT)
            ++history.count;
        if (!ramOnly && !saveHistory())
            ramOnly = true;
        drawHistory();
        notice(memoryWarning());
    } else {
        const char *messages[] = {"", "Syntax Error", "Division by zero", "Overflow"};
        notice(messages[status], ramOnly);
    }
    length = 0;
    input[0] = 0;
    drawInput();
}

static void append(char key)
{
    if (length == LIMIT) {
        notice("Input limit", true);
        return;
    }
    input[length++] = key;
    input[length] = 0;
    notice(memoryWarning());
    drawInput();
}

int main(void)
{
    ST7789_Init();
    initKeys();
    loadHistory();
    SystemCoreClockUpdate();
    SysTick_Config(SystemCoreClock / 1000u);
    drawScreen();

    uint32_t sampled = ms;
    uint32_t changed = ms;
    uint32_t pressed = ms;
    char candidate = 0;
    char stable = 0;
    bool waitRelease = false;

    for (;;) {
        const uint32_t now = ms;
        if (now - sampled < 5u)
            continue;
        sampled = now;
        if (noticeTimed && now - noticeAt >= 800u)
            notice(memoryWarning());

        const char raw = scan();
        if (raw != candidate) {
            candidate = raw;
            changed = now;
        }
        if (candidate == stable || now - changed < 20u)
            continue;

        const char previous = stable;
        stable = candidate;
        if (previous && previous != badKey)
            drawKey(previous, false);

        if (stable == badKey) {
            notice("Keyboard Error", true);
            waitRelease = true;
        } else if (waitRelease) {
            waitRelease = stable != 0;
        } else if (previous && stable) {
            waitRelease = true;
        } else if (stable) {
            pressed = now;
            drawKey(stable, true);
            if (stable != '=')
                append(stable);
        } else if (previous == '=') {
            equals(now - pressed >= 2000u);
        }
    }
}
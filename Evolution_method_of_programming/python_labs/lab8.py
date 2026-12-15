"""Настройка модели COCOMO методом генетического программирования."""
import argparse
from functools import lru_cache
import random

import matplotlib.pyplot as plt
from matplotlib.widgets import Button, TextBox
import numpy as np

# строки таблицы 8.1: идентификатор, килостроки, фактические человеко-месяцы.
DATA = np.array([
    (1, 90.2, 115.8), (2, 46.2, 96), (3, 46.5, 79), (4, 54.5, 909.8),
    (5, 31.1, 39.6), (6, 67.5, 98.4), (7, 12.8, 18.9), (8, 10.5, 10.3),
    (9, 21.5, 28.5), (10, 3.1, 7), (11, 4.2, 9), (12, 7.8, 7.3),
    (13, 2.1, 5), (14, 5, 8.4), (15, 78.6, 98.7), (16, 9.7, 15.6),
    (17, 12.5, 23.9), (18, 100.8, 138.3),
])
SIZE, EPOCHS, PC, PM = 144, 150, .72, .24
OPERATORS = ('+', '-', '*')


def split(seed):
    order = np.random.default_rng(seed).permutation(len(DATA))
    return DATA[np.sort(order[:13])], DATA[np.sort(order[13:])]


@lru_cache(maxsize=60000)
def evaluate(tree):
    if len(tree) == 1:
        return tree[0]
    op, left, right = tree
    a, b = evaluate(left), evaluate(right)
    if op == '+':
        return a + b
    if op == '-':
        return a - b
    return a * b


def coefficients(model):
    a, b = (evaluate(branch) for branch in model)
    return float(np.clip(a, .05, 30)), float(np.clip(b, .1, 2.5))


def predictions(model, data):
    a, b = coefficients(model)
    return a * data[:, 1] ** b


def distance(model, data):
    return float(np.abs(predictions(model, data) - data[:, 2]).sum())


def nodes(tree, path=()):
    yield path, tree
    for index, child in enumerate(tree[1:], 1):
        yield from nodes(child, (*path, index))


def replace(tree, path, branch):
    if not path:
        return branch
    index, *rest = path
    return (*tree[:index], replace(tree[index], rest, branch), *tree[index + 1:])


def make_tree(rng, maximum, depth):
    if depth == 0 or rng.random() < .55:
        return (rng.uniform(.1, maximum),)
    return (rng.choice(OPERATORS), make_tree(rng, maximum, depth - 1),
            make_tree(rng, maximum, depth - 1))


def evolve(train, seed):
    rng = random.Random(seed)
    population = [(make_tree(rng, 6, 2), make_tree(rng, 2, 2))
                  for _ in range(SIZE)]

    @lru_cache(maxsize=30000)
    def score(model):
        complexity = sum(sum(1 for _ in nodes(branch)) for branch in model)
        return distance(model, train), complexity

    history = []
    ranks = list(range(SIZE, 0, -1))
    for epoch in range(EPOCHS + 1):
        population.sort(key=score)
        elite = population[0]
        history.append(score(elite)[0])
        if epoch == EPOCHS:
            return elite, history
        pool = rng.choices(population, weights=ranks, k=2 * (SIZE - 1))
        next_population = [elite]
        for index in range(SIZE - 1):
            parent, donor = pool[2 * index:2 * index + 2]
            child = list(parent)
            gene = rng.randrange(2)
            path, selected = rng.choice(list(nodes(parent[gene])))
            action = rng.random()
            if action < PC:
                _, replacement = rng.choice(list(nodes(donor[gene])))
            elif action < PC + PM:
                if len(selected) > 1 and rng.random() < .40:
                    replacement = (evaluate(selected),)
                else:
                    scale = (1 if gene == 0 else .30) * (.02 ** (epoch / EPOCHS))
                    replacement = ('+', selected, (rng.gauss(0, scale),))
            else:
                next_population.append(parent)
                continue
            changed = replace(parent[gene], path, replacement)
            if max(len(p) for p, _ in nodes(changed)) <= 5:
                child[gene] = changed
            next_population.append(tuple(child))
        population = next_population


def run(seed):
    train, test = split(seed)
    model, trend = evolve(train, seed)
    a, b = coefficients(model)
    print(f'seed={seed}: E = {a:.8f} L^{b:.8f}', flush=True)
    print('Train IDs:', train[:, 0].astype(int), flush=True)
    print('Test IDs:', test[:, 0].astype(int), flush=True)
    print(f'MD train: {distance(model, train):.6f}; '
          f'MD test: {distance(model, test):.6f}', flush=True)
    print(f'MD initial elite: {trend[0]:.6f}', flush=True)
    return train, test, model, trend


def data_window(train, test):
    fig, axis = plt.subplots(figsize=(8, 6))
    fig.canvas.manager.set_window_title('ЛР 8 | Входные проекты НАСА')
    axis.set_axis_off()
    train_ids = set(train[:, 0])
    rows = [' №    L, тыс. строк    E факт, чел.-мес.   Выборка']
    for project, size, effort in DATA:
        label = 'обучение' if project in train_ids else 'тест'
        rows.append(f'{int(project):2}       {size:6.1f}            {effort:6.1f}       {label}')
    axis.text(.04, .98, '\n'.join(rows), va='top', fontfamily='monospace',
              fontsize=11, linespacing=1.38)
    return fig


def interface(seed, include_data=False):
    fig, axes = plt.subplots(1, 3, figsize=(12, 6))
    fig.canvas.manager.set_window_title('ЛР 8 | Диалог и калибровка COCOMO')
    fig.subplots_adjust(left=.075, right=.97, top=.73, bottom=.22, wspace=.37)
    title = fig.suptitle('', y=.95, fontsize=15)
    status = fig.text(.10, .82, '', va='center', color='#17384e')
    seed_box = TextBox(fig.add_axes([.16, .08, .11, .05]), 'Seed ', str(seed))
    train_button = Button(fig.add_axes([.30, .08, .20, .05]), 'Обучить и проверить')
    data_button = Button(fig.add_axes([.53, .08, .19, .05]), 'Входные данные')
    state = {}

    def execute(_):
        try:
            choice = int(seed_box.text)
            if not 0 <= choice < 2 ** 32:
                raise ValueError
        except ValueError:
            status.set_text('Введите целый seed от 0 до 4 294 967 295.')
            fig.canvas.draw_idle()
            return
        train, test, model, trend = run(choice)
        state['sets'] = train, test
        a, b = coefficients(model)
        title.set_text(f'COCOMO: E = {a:.6f} × L^{b:.6f}')
        scores = [distance(model, subset) for subset in (train, test)]
        status.set_text(f'Проекты 13 / 5   MD обучение {scores[0]:.2f}   '
                        f'MD тест {scores[1]:.2f} чел.-мес.\n'
                        'MD — сумма абсолютных ошибок на соответствующем наборе')
        for axis in axes:
            axis.clear()
        axes[0].plot(trend, color='#33658a')
        axes[0].set(title='Обучение', xlabel='Эпоха', ylabel='Лучший MD')
        axes[1].bar(['Обучение', 'Тест'], scores, color=['#33658a', '#bd5d38'])
        axes[1].set(title='Ошибка по выборкам', ylabel='MD, чел.-мес.')
        axes[2].scatter(train[:, 1], train[:, 2], s=18, label='Обучение, факт')
        axes[2].scatter(test[:, 1], test[:, 2], s=38, marker='x', label='Тест, факт')
        grid = np.linspace(DATA[:, 1].min(), DATA[:, 1].max(), 200)
        axes[2].plot(grid, a * grid ** b, color='#1f3b4e', label='Модель')
        axes[2].set(title='Факт и модель', xlabel='L, тыс. строк',
                    ylabel='Чел.-мес.', yscale='log')
        axes[2].legend(fontsize=7)
        fig.canvas.draw_idle()

    def show_data(_):
        data_window(*state['sets']).show()

    train_button.on_clicked(execute)
    data_button.on_clicked(show_data)
    execute(None)
    if include_data:
        show_data(None)
    return seed_box, train_button, data_button


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--seed', type=int, default=25)
    parser.add_argument('--no-gui', action='store_true')
    parser.add_argument('--show-data', action='store_true')
    args = parser.parse_args()
    if not 0 <= args.seed < 2 ** 32:
        parser.error('seed должен быть в диапазоне от 0 до 2^32 - 1')
    if args.no_gui:
        run(args.seed)
    else:
        widgets = interface(args.seed, args.show_data)
        plt.show()


if __name__ == '__main__':
    main()

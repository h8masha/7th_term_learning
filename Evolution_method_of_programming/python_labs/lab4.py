"""Генетическое программирование. Символьная регрессия, вариант 9."""
from functools import lru_cache
from pathlib import Path
import random

import matplotlib.pyplot as plt
from matplotlib.widgets import Slider
import numpy as np

TERMINALS = ('x', 'y', -1, 0, 1, 2)
ARITIES = {'+': 2, '-': 2, '*': 2, '/': 2, 'sin': 1, 'cos': 1,
           'abs': 1, 'exp': 1, 'sqrt': 1, 'square': 1}
SIZE = 600
GENERATIONS = 120
PC, PM = .80, .17
MAX_DEPTH = 6


def target(x, y):
    return np.sin(x) + np.sin(y ** 2)


def generate(rng, depth):
    if depth == 0 or rng.random() < .26:
        return (rng.choice(TERMINALS),)
    op = rng.choice(tuple(ARITIES))
    return (op, *(generate(rng, depth - 1) for _ in range(ARITIES[op])))


def evaluate(tree, x, y):
    op, *branches = tree
    if not branches:
        return {'x': x, 'y': y}.get(op, op)
    values = [evaluate(branch, x, y) for branch in branches]
    if op == '+':
        return values[0] + values[1]
    if op == '-':
        return values[0] - values[1]
    if op == '*':
        return np.clip(values[0] * values[1], -1e8, 1e8)
    if op == '/':
        first, second = np.broadcast_arrays(*values)
        return np.divide(first, second, out=np.ones_like(first, dtype=float),
                         where=np.abs(second) > 1e-8)
    functions = {'sin': np.sin, 'cos': np.cos, 'abs': np.abs,
                 'exp': lambda a: np.exp(np.clip(a, -10, 10)),
                 'sqrt': lambda a: np.sqrt(np.abs(a)),
                 'square': lambda a: np.minimum(np.square(a), 1e8)}
    return functions[op](values[0])


def paths(tree, prefix=()):
    yield prefix, tree
    for i, branch in enumerate(tree[1:], 1):
        yield from paths(branch, (*prefix, i))


def replace(tree, path, branch):
    if not path:
        return branch
    i, *rest = path
    return (*tree[:i], replace(tree[i], rest, branch), *tree[i + 1:])


def formula(tree):
    op, *branches = tree
    parts = [formula(branch) for branch in branches]
    if not parts:
        return str(op)
    if len(parts) == 1:
        return f'{op}({parts[0]})'
    return f'({parts[0]} {op} {parts[1]})'


def evolve(x, y, labels):
    rng = random.Random(25)

    @lru_cache(maxsize=40000)
    def score(tree):
        mse = float(np.mean((evaluate(tree, x, y) - labels) ** 2))
        return mse + 1e-8 * sum(1 for _ in paths(tree))

    def tournament(population):
        return min(rng.sample(population, 5), key=score)

    population = [generate(rng, rng.randint(1, 5)) for _ in range(SIZE)]
    history = []
    for generation in range(GENERATIONS + 1):
        elite = min(population, key=score)
        history.append(elite)
        mse = np.mean((evaluate(elite, x, y) - labels) ** 2)
        print(f'{generation:3d} MSE={mse:.6g} {formula(elite)}')
        if mse < 1e-14 or generation == GENERATIONS:
            return history
        next_population = [elite]
        while len(next_population) < SIZE:
            parent = tournament(population)
            path, _ = rng.choice(list(paths(parent)))
            chance = rng.random()
            child = parent
            if chance < PC:
                second = tournament(population)
                _, branch = rng.choice(list(paths(second)))
                child = replace(parent, path, branch)
            elif chance < PC + PM:
                child = replace(parent, path, generate(rng, rng.randint(0, 3)))
            depth = max(len(p) for p, _ in paths(child))
            next_population.append(child if depth <= MAX_DEPTH else parent)
        population = next_population


def draw_tree(axis, tree):
    axis.clear()
    axis.axis('off')
    layout = {}

    def visit(branch, path):
        if len(branch) == 1:
            horizontal = sum(1 for p in layout if layout[p][2])
            leaf = True
        else:
            children = [visit(child, (*path, i))
                        for i, child in enumerate(branch[1:], 1)]
            horizontal = sum(children) / len(children)
            leaf = False
        layout[path] = (horizontal, -len(path), leaf, branch[0])
        return horizontal

    visit(tree, ())
    for path, (x, y, _, label) in layout.items():
        if path:
            px, py, *_ = layout[path[:-1]]
            axis.plot([px, x], [py, y], color='#587184', zorder=1)
        axis.scatter(x, y, s=650, color='#d7e9f4', edgecolor='#33658a', zorder=2)
        axis.text(x, y, str(label), ha='center', va='center', zorder=3)
    axis.margins(.3)


def main():
    rng = np.random.default_rng(25)
    x, y = rng.uniform(-1, 1, (2, 100))
    history = evolve(x, y, target(x, y))
    best = history[-1]
    grid = np.linspace(-1, 1, 61)
    xx, yy = np.meshgrid(grid, grid)
    original = target(xx, yy)
    prediction = evaluate(best, xx, yy)
    print(f'Проверочная сетка, MSE: {np.mean((original - prediction) ** 2):.6g}')
    print(f'Проверочная сетка, max |ошибка|: {np.max(np.abs(original - prediction)):.6g}')

    fig = plt.figure(figsize=(10, 6), layout='constrained')
    axis = fig.add_subplot(projection='3d')
    axis.plot_surface(xx, yy, original, color='#3987bb', alpha=.50,
                      label='Цель: sin(x) + sin(y^2)')
    axis.plot_wireframe(xx, yy, np.broadcast_to(prediction, xx.shape),
                        color='#ba4b28', rstride=5, cstride=5,
                        linewidth=.8, label='Найденная формула')
    axis.set(xlabel='x', ylabel='y', zlabel='f(x, y)')
    axis.legend(loc='upper left')
    fig.savefig(Path.cwd() / 'lab4_surfaces.png', dpi=150)

    tree_fig, tree_axis = plt.subplots(figsize=(10, 5))
    tree_fig.subplots_adjust(bottom=.20)
    slider = Slider(tree_fig.add_axes([.20, .06, .62, .035]), 'Поколение', 0,
                    max(1, len(history) - 1), valinit=0, valstep=1)

    def update(value):
        generation = min(int(value), len(history) - 1)
        tree = history[generation]
        draw_tree(tree_axis, tree)
        tree_axis.set_title(f'Поколение {generation}\n{formula(tree)}', wrap=True)
        tree_fig.canvas.draw_idle()

    slider.on_changed(update)
    slider.set_val(len(history) - 1)
    tree_fig.savefig(Path.cwd() / 'lab4_tree.png', dpi=150)
    plt.show()


if __name__ == '__main__':
    main()

"""Оптимизация многомерных функций с помощью эволюционной стратегии."""
import argparse
from pathlib import Path
from statistics import mean
from time import perf_counter

import matplotlib.pyplot as plt
from matplotlib.widgets import Slider
import numpy as np


def objective(points):
    """Функция 9 из приложения 1, минимум равен нулю."""
    return np.sum(np.abs(points) ** np.arange(2, points.shape[-1] + 2), axis=-1)


def evolve(dimension, size, probability, seed):
    rng = np.random.default_rng(seed)
    points = rng.uniform(-1, 1, (size, dimension))
    steps = np.full_like(points, 0.25)
    history = [points.copy()]
    values = [float(objective(points).min())]
    stagnant = 0
    for _ in range(100):
        parents = rng.integers(size, size=5 * size)
        child_steps = steps[parents].copy()
        children = points[parents].copy()
        mutate = rng.random(len(parents)) < probability
        count = np.count_nonzero(mutate)
        shared = rng.normal(size=(count, 1)) / np.sqrt(2 * dimension)
        local = rng.normal(size=(count, dimension)) / np.sqrt(2 * np.sqrt(dimension))
        child_steps[mutate] *= np.exp(shared + local)
        np.clip(child_steps, 1e-10, 2, out=child_steps)
        children[mutate] += child_steps[mutate] * rng.normal(size=(count, dimension))
        np.clip(children, -1, 1, out=children)
        candidates = np.concatenate((points, children))
        candidate_steps = np.concatenate((steps, child_steps))
        survivors = np.argsort(objective(candidates), kind='stable')[:size]
        points, steps = candidates[survivors], candidate_steps[survivors]
        history.append(points.copy())
        values.append(float(objective(points[0])))
        stagnant = stagnant + 1 if values[-1] == values[-2] else 0
        if stagnant >= 20:
            break
    return history, values


def population_chart(history):
    fig, axis = plt.subplots(figsize=(8, 6))
    fig.canvas.manager.set_window_title("ЛР 5 | Пошаговый просмотр ЭС")
    fig.subplots_adjust(bottom=.18)
    line = np.linspace(-1, 1, 150)
    x, y = np.meshgrid(line, line)
    axis.contourf(x, y, objective(np.stack((x, y), axis=-1)), levels=20,
                  cmap='Blues')
    cloud = axis.scatter(*history[0].T, s=22, color='orange', label='Особи')
    marker = axis.scatter([], [], marker='*', s=140, color='crimson',
                          label='Лучшее найденное решение')
    axis.scatter(0, 0, marker='+', s=140, color='black', label='Точный минимум')
    axis.set(xlabel='x1', ylabel='x2', aspect='equal')
    axis.legend(loc='upper right')
    slider = Slider(fig.add_axes([.20, .06, .62, .035]), 'Поколение', 0,
                    len(history) - 1, valinit=0, valstep=1)

    def update(value):
        generation = int(value)
        points = history[generation]
        best = points[np.argmin(objective(points))]
        cloud.set_offsets(points)
        marker.set_offsets(best.reshape(1, 2))
        axis.set_title(f'Поколение {generation}, f = {objective(best):.3g}')
        fig.canvas.draw_idle()

    slider.on_changed(update)
    slider.set_val(len(history) - 1)
    return fig, slider


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--no-gui', action='store_true')
    args = parser.parse_args()
    settings = [(2, 40, .8), (2, 20, .8), (2, 80, .8),
                (2, 40, .2), (2, 40, 1), (3, 40, .8)]
    stats = []
    for dimension, size, probability in settings:
        start = perf_counter()
        runs = [evolve(dimension, size, probability, seed)
                for seed in range(25, 35)]
        elapsed = (perf_counter() - start) / len(runs)
        error = mean(values[-1] for _, values in runs)
        generations = mean(len(values) - 1 for _, values in runs)
        stats.append((elapsed, generations, error))
        print(f'n={dimension}, mu={size:2}, p={probability:.1f} '
              f'{elapsed:.4f} с, {generations:.1f} поколений, ошибка {error:.3e}')
    fig, axes = plt.subplots(1, 3, figsize=(11, 4), layout='constrained')
    fig.canvas.manager.set_window_title("ЛР 5 | Эксперименты ЭС")
    labels = [f'{n}/{mu}/{p:g}' for n, mu, p in settings]
    for axis, values, title in zip(axes, zip(*stats),
                                  ['Время, с', 'Поколения', 'Ошибка по f']):
        axis.bar(labels, values, color='#33658a')
        axis.set(title=title, xlabel='n / число родителей / вероятность мутации')
        axis.tick_params(axis='x', labelrotation=55)
    axes[-1].set_yscale('log')
    fig.savefig(Path.cwd() / 'lab5_dependencies.png', dpi=150)
    history, values = evolve(2, 40, .8, 25)
    print(f'Лучшее решение n=2: {history[-1][0]}, f = {values[-1]:.6g}')
    history3, values3 = evolve(3, 40, .8, 25)
    print(f'Лучшее решение n=3: {history3[-1][0]}, f = {values3[-1]:.6g}')
    population_fig, slider = population_chart(history)
    population_fig.savefig(Path.cwd() / 'lab5_population.png', dpi=150)
    if not args.no_gui:
        plt.show()


if __name__ == '__main__':
    main()

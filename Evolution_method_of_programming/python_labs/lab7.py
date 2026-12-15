"""Оптимизация суммы разных степеней методом роя частиц."""
import argparse
from time import perf_counter

import matplotlib.pyplot as plt
from matplotlib.widgets import Slider
import numpy as np


def objective(points):
    powers = np.arange(2, points.shape[-1] + 2)
    return np.sum(np.abs(points) ** powers, axis=-1)


def swarm(dimension, count, mutation, seed, max_epochs=100):
    rng = np.random.default_rng(seed)
    shape = (count, dimension)
    points = rng.uniform(-1, 1, shape)
    velocity = rng.uniform(-.2, .2, shape)
    personal = points.copy()
    scores = objective(points)
    winner = personal[np.argmin(scores)].copy()
    history = [(points.copy(), winner, float(scores.min()))]
    stale = 0
    for epoch in range(max_epochs):
        r1, r2 = rng.random(shape), rng.random(shape)
        inertia = .85 - .45 * epoch / max_epochs
        velocity = (inertia * velocity + 1.6 * r1 * (personal - points)
                    + 1.6 * r2 * (winner - points))
        np.clip(velocity, -.4, .4, out=velocity)
        proposal = points + velocity
        changed = rng.random(shape) < mutation
        sigma = .1 * (.01 / .1) ** (epoch / max_epochs)
        proposal[changed] += rng.normal(0, sigma, np.count_nonzero(changed))
        velocity[(proposal < -1) | (proposal > 1)] = 0
        points = np.clip(proposal, -1, 1)
        values = objective(points)
        improved = values < scores
        personal[improved] = points[improved]
        scores[improved] = values[improved]
        best = np.argmin(scores)
        winner, value = personal[best].copy(), float(scores[best])
        stale = stale + 1 if value == history[-1][2] else 0
        history.append((points.copy(), winner, value))
        if stale >= 25:
            break
    return history


def animation(history):
    fig, axis = plt.subplots(figsize=(8, 6))
    fig.canvas.manager.set_window_title('ЛР 7 | Пошаговый просмотр роя')
    fig.subplots_adjust(bottom=.18)
    line = np.linspace(-1, 1, 151)
    x, y = np.meshgrid(line, line)
    contour = axis.contourf(x, y, objective(np.stack((x, y), axis=-1)),
                            levels=20, cmap='Blues')
    fig.colorbar(contour, ax=axis, label='f(x₁, x₂)')
    cloud = axis.scatter([], [], color='#d56a16', s=22, label='Частицы')
    leader = axis.scatter([], [], color='crimson', s=125, marker='*',
                          label='Глобальный лучший')
    axis.scatter(0, 0, color='black', s=95, marker='+', label='Эталон')
    axis.set(xlabel='x₁', ylabel='x₂', aspect='equal')
    axis.legend(loc='upper right')
    slider = Slider(fig.add_axes([.19, .06, .65, .035]), 'Итерация', 0,
                    len(history) - 1, valstep=1, valinit=0)

    def update(value):
        epoch = int(value)
        points, best, score = history[epoch]
        cloud.set_offsets(points)
        leader.set_offsets(best[None, :])
        axis.set_title(f'Итерация {epoch}   f(gbest) = {score:.3e}')
        fig.canvas.draw_idle()

    slider.on_changed(update)
    update(0)
    return slider


def experiments():
    settings = [(2, 20, .05), (2, 40, .05), (2, 80, .05),
                (2, 40, 0), (2, 40, .2), (3, 40, .05),
                (5, 40, .05), (10, 40, .05)]
    outcomes = []
    histories = []
    for dimension, count, probability in settings:
        start = perf_counter()
        runs = [swarm(dimension, count, probability, seed)
                for seed in range(25, 35)]
        elapsed = (perf_counter() - start) / len(runs)
        error = np.mean([run[-1][2] for run in runs])
        epochs = np.mean([len(run) - 1 for run in runs])
        outcomes.append((elapsed, epochs, error))
        histories.append(runs[0])
        print(f'n={dimension:2} N={count:2} Pm={probability:g}: '
              f'{elapsed:.4f} с, {epochs:.1f} ит., f={error:.3e}', flush=True)
    return settings, outcomes, histories


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--no-gui', action='store_true')
    args = parser.parse_args()
    settings, outcomes, histories = experiments()
    baseline = histories[1]
    print('Лучшие координаты n=2:', baseline[-1][1], flush=True)
    slider = animation(baseline)
    fig, axes = plt.subplots(2, 2, figsize=(11, 7), layout='constrained')
    fig.canvas.manager.set_window_title('ЛР 7 | Эксперименты PSO')
    labels = [f'{d}/{n}/{p:g}' for d, n, p in settings]
    for axis, values, title in zip(axes.flat, zip(*outcomes),
                                  ['Поиск, с', 'Итерации', 'Ошибка относительно нуля']):
        axis.bar(labels, values, color='#33658a')
        axis.set(title=title, xlabel='Размерность / частицы / Pm')
        axis.tick_params(axis='x', labelrotation=35)
    axes[1, 0].set_yscale('log')
    for index in (1, 5, 6, 7):
        axes[1, 1].semilogy([max(row[2], 1e-300) for row in histories[index]],
                            label=f'n={settings[index][0]}')
    axes[1, 1].set(title='Сходимость, seed 25', xlabel='Итерация', ylabel='Лучшее f')
    axes[1, 1].legend()
    if not args.no_gui:
        plt.show()


if __name__ == '__main__':
    main()

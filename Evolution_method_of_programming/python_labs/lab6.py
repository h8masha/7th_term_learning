"""Муравьиная оптимизация гамильтонова пути и тура wi29."""
import argparse
from time import perf_counter

import matplotlib.pyplot as plt
from matplotlib.widgets import Slider
import numpy as np
from scipy.optimize import Bounds, LinearConstraint, milp

COORDS = np.array([
    [20833.3333, 17100], [20900, 17066.6667], [21300, 13016.6667],
    [21600, 14150], [21600, 14966.6667], [21600, 16500],
    [22183.3333, 13133.3333], [22583.3333, 14300], [22683.3333, 12716.6667],
    [23616.6667, 15866.6667], [23700, 15933.3333], [23883.3333, 14533.3333],
    [24166.6667, 13250], [25149.1667, 12365.8333], [26133.3333, 14500],
    [26150, 10550], [26283.3333, 12766.6667], [26433.3333, 13433.3333],
    [26550, 13850], [26733.3333, 11683.3333], [27026.1111, 13051.9444],
    [27096.1111, 13415.8333], [27153.6111, 13203.3333], [27166.6667, 9833.3333],
    [27233.3333, 10450], [27233.3333, 11783.3333], [27266.6667, 10383.3333],
    [27433.3333, 12400], [27462.5000, 12992.2222],
])
N = len(COORDS)
DIST = np.floor(np.linalg.norm(COORDS[:, None] - COORDS[None, :], axis=2) + .5)


def edges(route, closed):
    return (route, np.roll(route, -1)) if closed else (route[:-1], route[1:])


def cost(route, closed):
    return int(DIST[edges(route, closed)].sum())


def exact_open():
    """Точное решение через цикл с фиктивной вершиной и отсечение подциклов."""
    size = N + 1
    i, j = np.triu_indices(size, 1)
    weights = np.pad(DIST, ((0, 1), (0, 1)))[i, j]
    rows = [((i == k) | (j == k)).astype(float) for k in range(size)]
    limits = [2.] * size
    while True:
        answer = milp(weights, integrality=np.ones(len(i)),
                      bounds=Bounds(0, 1),
                      constraints=LinearConstraint(rows, limits, [2.] * size + [np.inf] * (len(rows) - size)),
                      options={'mip_rel_gap': 0})
        if not answer.success:
            raise RuntimeError(answer.message)
        neighbors = [[] for _ in range(size)]
        for a, b in zip(i[answer.x > .5], j[answer.x > .5]):
            neighbors[a].append(b)
            neighbors[b].append(a)
        remaining = set(range(size))
        components = []
        while remaining:
            start = max(remaining)
            route = [start]
            previous = -1
            while True:
                current = route[-1]
                following = next(k for k in neighbors[current] if k != previous)
                if following == start:
                    break
                route.append(following)
                previous = current
            remaining.difference_update(route)
            components.append(route)
        if len(components) == 1:
            path = np.array(components[0][1:])
            assert cost(path, False) == round(answer.fun)
            return path
        for route in components:
            inside = np.isin(i, route) ^ np.isin(j, route)
            rows.append(inside.astype(float))
            limits.append(2.)


def two_opt(route, closed):
    """Разворот сегмента по лучшему улучшению суммы двух граничных ребер."""
    route = route.copy()
    starts, ends = np.triu_indices(N, 1)
    valid = (starts != 0) | (ends != N - 1)
    starts, ends = starts[valid], ends[valid]
    while True:
        left = route[(starts - 1) % N]
        right = route[(ends + 1) % N]
        first, last = route[starts], route[ends]
        delta_left = DIST[left, last] - DIST[left, first]
        delta_right = DIST[first, right] - DIST[last, right]
        if not closed:
            delta_left[starts == 0] = 0
            delta_right[ends == N - 1] = 0
        delta = delta_left + delta_right
        winner = np.argmin(delta)
        if delta[winner] >= 0:
            return route
        a, b = starts[winner], ends[winner]
        route[a:b + 1] = route[a:b + 1][::-1]


def ants(closed, seed, count=24, evaporation=.25, epochs=70):
    rng = np.random.default_rng(seed)
    pheromone = np.ones_like(DIST)
    heuristic = np.maximum(DIST, 1) ** -3
    best, scores, history = None, [], []
    for _ in range(epochs):
        desirability = pheromone * heuristic
        routes = np.empty((count, N), dtype=int)
        routes[:, 0] = rng.integers(N, size=count)
        row = np.arange(count)
        available = np.ones((count, N), dtype=bool)
        available[row, routes[:, 0]] = False
        for step in range(1, N):
            weights = desirability[routes[:, step - 1]] * available
            cumulative = np.cumsum(weights, axis=1)
            draws = rng.random(count) * cumulative[:, -1]
            routes[:, step] = (cumulative <= draws[:, None]).sum(axis=1)
            available[row, routes[:, step]] = False
        ranking = sorted(routes, key=lambda route: cost(route, closed))
        winner = two_opt(ranking[0], closed)
        if best is None or cost(winner, closed) < cost(best, closed):
            best = winner
        history.append(best.copy())
        scores.append(cost(best, closed))
        pheromone *= 1 - evaporation
        for route in [*ranking[:4], winner, best]:
            i, j = edges(route, closed)
            deposit = 5000 / cost(route, closed)
            pheromone[i, j] += deposit
            pheromone[j, i] += deposit
        np.maximum(pheromone, .005, out=pheromone)
    return history, scores


def genetic(seed, pc, pm, crossover, mutation, size=48, epochs=100):
    rng = np.random.default_rng(seed)
    population = np.array([rng.permutation(N) for _ in range(size)])
    history = []
    for generation in range(epochs + 1):
        values = DIST[population, np.roll(population, -1, axis=1)].sum(axis=1)
        elite = population[np.argmin(values)]
        history.append(cost(elite, True))
        if generation == epochs:
            return elite.copy(), history
        choices = rng.integers(size, size=(size - 1, 2, 4))
        parents = choices[np.arange(size - 1)[:, None], np.arange(2),
                          np.argmin(values[choices], axis=2)]
        offspring = [elite]
        for first, second in population[parents]:
            child = first.copy()
            if rng.random() < pc:
                if crossover == 'OX':
                    a, b = sorted(rng.choice(N, 2, replace=False))
                    kept = np.arange(a, b + 1)
                    fill = np.r_[b + 1:N, 0:a]
                    order = np.roll(second, -b - 1)
                else:
                    kept = np.sort(rng.choice(N, N // 3, replace=False))
                    fill = np.setdiff1d(np.arange(N), kept)
                    order = second
                child[fill] = order[~np.isin(order, first[kept])]
            if rng.random() < pm:
                a, b = sorted(rng.choice(N, 2, replace=False))
                if mutation == 'swap':
                    child[a], child[b] = child[b], child[a]
                else:
                    child[a:b + 1] = child[a:b + 1][::-1]
            offspring.append(child)
        population = np.array(offspring)


def route_figure(path_run, tour_run, reference):
    fig, axes = plt.subplots(1, 2, figsize=(11, 6))
    fig.canvas.manager.set_window_title('ЛР 6 | Маршруты wi29')
    fig.subplots_adjust(bottom=.17, top=.85, wspace=.28)
    fig.suptitle('Муравьиный алгоритм на графе wi29', fontsize=15)
    lines = []
    for axis in axes:
        axis.scatter(*COORDS.T, s=12, color='#17384e', zorder=3)
        for k, (x, y) in enumerate(COORDS, 1):
            axis.annotate(str(k), (x, y), xytext=(3, 4),
                          textcoords='offset points', fontsize=7)
        line, = axis.plot([], [], color='#007d8c', lw=1.6)
        lines.append(line)
        axis.set(xlabel='Координата x', ylabel='Координата y', aspect='equal')
    slider = Slider(fig.add_axes([.20, .06, .63, .035]), 'Итерация', 1,
                    len(path_run[0]), valstep=1, valinit=1)

    def update(value):
        k = int(value) - 1
        for index, (axis, line, run, title, optimum) in enumerate(zip(
                axes, lines, [path_run, tour_run], ['Открытый путь', 'Замкнутый тур'],
                [reference, 27603])):
            route = run[0][k]
            if index:
                route = np.r_[route, route[0]]
            line.set_data(*COORDS[route].T)
            axis.set_title(f'{title}\nДлина {run[1][k]}   Эталон {optimum}')
            axis.relim()
            axis.update_datalim(COORDS)
            axis.autoscale_view()
        fig.canvas.draw_idle()

    slider.on_changed(update)
    slider.set_val(len(path_run[0]))
    return slider


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--no-gui', action='store_true')
    args = parser.parse_args()
    t0 = perf_counter()
    reference = cost(exact_open(), False)
    print(f'Точный открытый путь: {reference}; MILP {perf_counter() - t0:.3f} с', flush=True)
    path = ants(False, 25)
    tour = ants(True, 25)
    print(f'МА seed=25: путь {path[1][-1]}, тур {tour[1][-1]}', flush=True)
    print('Путь:', path[0][-1] + 1)
    print('Тур (замыкается):', tour[0][-1] + 1)
    for count, rho in [(24, .25), (12, .25), (24, .55)]:
        start = perf_counter()
        values = [ants(True, seed, count, rho)[1][-1] for seed in range(25, 30)]
        print(f'МА: m={count}, rho={rho:g}, туры={values}, '
              f'{(perf_counter() - start) / 5:.3f} с/запуск', flush=True)
    settings = [('OX', 'inv', .8, .15), ('OX', 'inv', .4, .15),
                ('OX', 'inv', .8, .35), ('PBX', 'inv', .8, .15),
                ('OX', 'swap', .8, .15)]
    summaries = []
    for cross, mutation, pc, pm in settings:
        start = perf_counter()
        runs = [genetic(seed, pc, pm, cross, mutation)[1] for seed in range(25, 30)]
        elapsed = (perf_counter() - start) / len(runs)
        means = np.mean(runs, axis=0)
        label = f'{cross}/{mutation}, {pc:g}/{pm:g}'
        summaries.append((label, means, elapsed))
        print(f'ГА {label}: средняя длина {means[-1]:.1f}, '
              f'разрыв {means[-1] - 27603:.1f}, время {elapsed:.3f} с', flush=True)
    slider = route_figure(path, tour, reference)
    fig, axes = plt.subplots(1, 3, figsize=(12, 5), layout='constrained')
    fig.canvas.manager.set_window_title('ЛР 6 | Сравнение МА и ГА')
    for label, means, _ in summaries:
        axes[0].plot(means, label=label)
    axes[0].plot(tour[1], '--', label='МА, seed 25')
    axes[0].axhline(27603, color='black', ls=':', label='Эталон')
    axes[0].set(xlabel='Итерация', ylabel='Длина тура', title='Сходимость')
    axes[0].legend(fontsize=7)
    labels = [r[0] for r in summaries]
    axes[1].barh(labels, [r[1][-1] - 27603 for r in summaries])
    axes[1].set(xlabel='Длина сверх 27 603', title='Средний разрыв ГА')
    axes[2].barh(labels, [r[2] for r in summaries])
    axes[2].set(xlabel='Секунды', title='Среднее время ГА')
    if not args.no_gui:
        plt.show()


if __name__ == '__main__':
    main()

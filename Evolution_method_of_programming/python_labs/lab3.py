"""Рюкзак 0/1, вариант 25. Запуск: python lab3.py."""
from pathlib import Path
import random
from statistics import mean
from time import perf_counter

import matplotlib.pyplot as plt

SMALL = (50, list(zip([70,20,39,37,7,5,10], [31,10,20,19,4,3,6])))
LARGE = (12044, [
    (794,881),(822,526),(486,117),(262,663),(1,313),(663,197),
    (471,484),(760,139),(374,210),(771,866),(273,699),(802,13),
    (730,779),(415,18),(539,333),(683,905),(193,621),(554,307),
    (806,378),(266,390),(804,127),(686,1000),(845,54),(336,423),
    (94,747),(801,398),(805,981),(446,246),(94,980),(198,893),
    (635,671),(292,890),(952,448),(589,832),(201,797),(656,517),
    (361,471),(933,706),(910,410),(515,86),(645,747),(698,266),
    (806,488),(977,785),(29,173),(362,22),(602,124),(305,590),
    (590,362),(90,257),
])


def exact(capacity, items):
    """Находит точную стоимость динамическим программированием."""
    best = [0] * (capacity + 1)
    for value, weight in items:
        for limit in range(capacity, weight - 1, -1):
            best[limit] = max(best[limit], best[limit - weight] + value)
    return best[capacity]


def totals(bits, items):
    value = sum(v for bit, (v, _) in zip(bits, items) if bit)
    weight = sum(w for bit, (_, w) in zip(bits, items) if bit)
    return value, weight


def evolve(capacity, items, size, pc, pm, mode, seed):
    rng = random.Random(seed)
    n = len(items)
    light = sorted(range(n), key=lambda i: items[i][0] / items[i][1])

    def repair(bits):
        _, weight = totals(bits, items)
        for i in light:
            if weight <= capacity:
                break
            if bits[i]:
                bits[i] = 0
                weight -= items[i][1]
        return bits

    def score(bits):
        return totals(bits, items)[0]

    population = [repair(rng.choices([0, 1], k=n)) for _ in range(size)]
    history = []
    for generation in range(121):
        elite = max(population, key=score)
        history.append(score(elite))
        if generation == 120:
            return elite, history
        next_population = [elite]
        while len(next_population) < size:
            first, second = [max(rng.sample(population, 3), key=score)
                             for _ in range(2)]
            child = first.copy()
            if rng.random() < pc:
                if mode == 'one-point':
                    cut = rng.randrange(1, n)
                    child[cut:] = second[cut:]
                else:
                    child = [rng.choice(pair) for pair in zip(first, second)]
            child = [bit ^ (rng.random() < pm) for bit in child]
            next_population.append(repair(child))
        population = next_population


def main():
    settings = [(60,.8,.02,'one-point'), (30,.8,.02,'one-point'),
                (100,.8,.02,'one-point'), (60,.4,.02,'one-point'),
                (60,.8,.08,'one-point'), (60,.8,.02,'uniform'),
                (60,.4,.02,'uniform')]
    fig, axes = plt.subplots(2, 1, figsize=(10, 7), layout='constrained')
    for axis, (name, data) in zip(axes, [('Простой набор 4', SMALL),
                                         ('Сложный набор 6', LARGE)]):
        optimum = exact(*data)
        print(f'{name}. Точная стоимость: {optimum}')
        for size, pc, pm, mode in settings:
            start = perf_counter()
            runs = [evolve(*data, size, pc, pm, mode, seed)
                    for seed in range(25, 30)]
            elapsed = (perf_counter() - start) / len(runs)
            label = f'{mode}, N={size}, Pc={pc}, Pm={pm}'
            gaps = [optimum - history[-1] for _, history in runs]
            print(f'{label:<39} {elapsed:.3f} с, средний разрыв {mean(gaps):.1f}')
            axis.plot([mean(values) for values in zip(*(h for _, h in runs))],
                      label=label)
        bits, history = max(runs, key=lambda run: run[1][-1])
        print('Предметы:', [i + 1 for i, bit in enumerate(bits) if bit])
        print('Стоимость и вес:', totals(bits, data[1]))
        axis.axhline(optimum, color='black', linestyle='--', label='Эталон')
        axis.set(title=name, xlabel='Поколение', ylabel='Средняя стоимость')
        axis.legend(fontsize=7, ncol=2)
    fig.savefig(Path.cwd() / 'lab3_results.png', dpi=150)
    plt.show()


if __name__ == '__main__':
    main()

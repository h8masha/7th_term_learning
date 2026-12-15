function run_lr4()
% reproduce the simulations, diagram captures and figures for variant 1.
root = fileparts(mfilename('fullpath'));
% результаты сохраняются рядом со скриптом, независимо от текущей папки MATLAB.
out = fullfile(root, 'results');
if ~exist(out, 'dir')
    mkdir(out);
end
models = {'lr4_scalar', 'lr4_system', 'lr4_euler'};
for i = 1:numel(models)
    name = models{i};
    % загружаем готовый SLX. построение блоков выполняется отдельно в build_lr4.
    load_system(fullfile(root, [name '.slx']));
    % capture the actual Simulink diagram with the native print command.
    print(['-s' name], '-dpng', '-r130', fullfile(out, [name '.png']));
end

% use a common interval and strict settings for the continuous runs.
% ограничиваем шаг ode45 и задаём относительный и абсолютный допуски.
strict = {'StopTime', '2', 'MaxStep', '0.01', 'RelTol', '1e-9', 'AbsTol', '1e-11'};
simScalar = sim('lr4_scalar', strict{:});
% To Workspace записал значения в log_y вместе с метками времени.
y = simScalar.get('log_y');
t = y.time;
state = y.signals.values;
% считаем аналитическое решение отдельно на каждом времени из Simulink.
exactScalar = (2 + t.^2/2).*exp(-t.^2);
% проверяем наибольшее отклонение первого ОДУ от точного решения.
assert(max(abs(state-exactScalar)) < 1e-6);
fig = figure('Visible', 'off');
subplot(1,2,1);
plot(t,state,'b-',t,exactScalar,'r--','LineWidth',1.3);
xlabel('t = x'); ylabel('y'); title('Solution of task 1');
legend('Simulink','Exact','Location','best'); grid on;
subplot(1,2,2);
% для первого ОДУ координаты расширенного состояния равны (t,y).
phase(t,state,'t = x','y','Augmented state (t, y)');
capture(fig,out,'01_scalar');

% compare values on identical times using the exact formulas.
continuous = sim('lr4_system', strict{:});
[t,x,y] = state_data(continuous);
% эти эталонные значения относятся к временной сетке непрерывного запуска.
[xExact,yExact] = reference(t);
assert(max(abs(x-xExact)) < 1e-4 && max(abs(y-yExact)) < 1e-4);
fig = figure('Visible','off');
subplot(1,2,1); time_plot(t,x,y,'Continuous solution');
subplot(1,2,2); phase(x,y,'x','y','Continuous phase trajectory');
capture(fig,out,'02_continuous');

steps = [0.1 0.05 0.01];
% пять столбцов: шаг, две максимальные ошибки, две конечные координаты.
errors = zeros(numel(steps),5);
runs = cell(size(steps));
workspace = get_param('lr4_euler','ModelWorkspace');
for i = 1:numel(steps)
    h = steps(i);
    % h задаёт одновременно период Unit Delay и множитель в формуле Эйлера.
    assignin(workspace,'h',h);
    runs{i} = sim('lr4_euler','StopTime','2');
    [tk,xk,yk] = state_data(runs{i});
    % сравниваем Эйлера с точными значениями именно в его узлах tk.
    [xRef,yRef] = reference(tk);
    % abs берёт модули отклонений, max находит максимум за весь запуск.
    errors(i,:) = [h max(abs(xRef-xk)) max(abs(yRef-yk)) xk(end) yk(end)];
    % verify every transition uses the same old pair for both updates.
    % diff даёт фактические приращения. 1:end-1 выбирает состояния в начале шагов.
    assert(max(abs(diff(xk)-h*(4*xk(1:end-1)-yk(1:end-1)))) < 1e-9);
    assert(max(abs(diff(yk)-h*(xk(1:end-1)+2*yk(1:end-1)))) < 1e-9);
end
assert(all(all(diff(errors(:,2:3),1,1)<0)));
% возвращаем базовый шаг и берём первый запуск для фазовой траектории.
assignin(workspace,'h',steps(1));
[tk,xk,yk] = state_data(runs{1});
fig = figure('Visible','off');
subplot(1,2,1);
stairs(tk,xk,'b-','LineWidth',1.3); hold on;
stairs(tk,yk,'r--','LineWidth',1.3);
xlabel('t'); ylabel('State'); title('Euler, h = 0.1');
legend('x','y','Location','best'); grid on;
subplot(1,2,2); phase(xk,yk,'x','y','Euler phase trajectory');
capture(fig,out,'03_discrete');

% overlay continuous and discrete results for all three update periods.
fig = figure('Visible','off');
for j = 1:2
    subplot(1,2,j); hold on;
    % trace имеет вид [время, x, y], поэтому x и y находятся в столбцах 2 и 3.
    col = 1+j;
    jref = [xExact yExact];
    plot(t,jref(:,j),'k-','LineWidth',1.5);
    for i = 1:numel(steps)
        [tk,xk,yk] = state_data(runs{i});
        trace = [tk xk yk];
        % рисуем значения ступеньками, чтобы были видны моменты обновления.
        stairs(tk,trace(:,col),'LineWidth',1.1);
    end
    xlabel('t'); grid on;
    labels = {'x','y'}; ylabel(labels{j});
    legend('Exact','h = 0.1','h = 0.05','h = 0.01','Location','best');
end
capture(fig,out,'04_steps');

% vary only a in y' = a*x + 2*y.
workspace = get_param('lr4_system','ModelWorkspace');
coefficients = [0.5 1 1.5];
fig = figure('Visible','off');
for i = 1:numel(coefficients)
    % меняем один коэффициент при x в уравнении для y, остальные настройки одинаковы.
    assignin(workspace,'a',coefficients(i));
    [ta,xa,ya] = state_data(sim('lr4_system',strict{:}));
    subplot(1,2,1); plot(ta,xa,'LineWidth',1.3); hold on;
    subplot(1,2,2); plot(ta,ya,'LineWidth',1.3); hold on;
end
% возвращаем исходный вариант перед сравнением решателей.
assignin(workspace,'a',1);
labels = {'x','y'};
for j = 1:2
    subplot(1,2,j); xlabel('t'); ylabel(labels{j}); grid on;
    legend('a = 0.5','a = 1','a = 1.5','Location','best');
end
capture(fig,out,'05_coefficients');

% run the same continuous equations with the fixed-step Runge-Kutta solver.
fixed = sim('lr4_system','SolverType','Fixed-step','Solver','ode4','FixedStep','0.1','StopTime','2');
[tf,xf,yf] = state_data(fixed);
% для ode4 вычисляем точные значения на его собственной сетке tf.
[xfRef,yfRef] = reference(tf);
% первая строка для ode45, вторая для ode4. столбцы соответствуют x и y.
solverErrors = [max(abs(x-xExact)) max(abs(y-yExact)); ...
    max(abs(xf-xfRef)) max(abs(yf-yfRef))];
fig = figure('Visible','off');
subplot(1,2,1); compare_solvers(t,x,tf,xf,'x');
subplot(1,2,2); compare_solvers(t,y,tf,yf,'y');
capture(fig,out,'06_solvers');

% сохраняем полноточные таблицы для отчёта, отдельно печатаем подписанные колонки.
dlmwrite(fullfile(out,'errors.csv'),errors,'precision','%.10g');
dlmwrite(fullfile(out,'solver_errors.csv'),solverErrors,'precision','%.10g');
dlmwrite(fullfile(out,'endpoints.csv'),[state(end) exactScalar(end); x(end) y(end)],'precision','%.10g');
fprintf('\nForward Euler: maximum errors and states at t = 2\n');
fprintf('%8s %14s %14s %14s %14s\n', 'h', 'Max error x', 'Max error y', 'x(2)', 'y(2)');
fprintf('%8.2f %14.6f %14.6f %14.6f %14.6f\n', errors.');

fprintf('\nContinuous solvers: maximum errors against the exact solution\n');
fprintf('%8s %14s %14s\n', 'Solver', 'Max error x', 'Max error y');
fprintf('%8s %14.6e %14.6e\n', 'ode45', solverErrors(1,1), solverErrors(1,2));
fprintf('%8s %14.6e %14.6e\n', 'ode4', solverErrors(2,1), solverErrors(2,2));
end

function [t,x,y] = state_data(result)
% read the two named signals recorded by the model.
sx = result.get('log_x');
sy = result.get('log_y');
t = sx.time;
x = sx.signals.values;
y = sy.signals.values;
% проверяем, что два значения одной строки относятся к одному моменту времени.
assert(isequal(t,sy.time));
end

function [x,y] = reference(t)
% точное решение второй задачи при a = 1 и начальных значениях (-1, 0).
x = -(1+t).*exp(3*t);
y = -t.*exp(3*t);
end

function phase(x,y,horizontal,vertical,caption)
plot(x,y,'b-','LineWidth',1.3); hold on;
% первый и последний элементы задают начало и конец фазовой траектории.
plot(x(1),y(1),'go','MarkerFaceColor','g');
plot(x(end),y(end),'rs','MarkerFaceColor','r');
xlabel(horizontal); ylabel(vertical); title(caption);
legend('Trajectory','Start','Finish','Location','best'); grid on;
end

function time_plot(t,x,y,caption)
plot(t,x,'b-',t,y,'r--','LineWidth',1.3);
xlabel('t'); ylabel('State'); title(caption);
legend('x','y','Location','best'); grid on;
end

function compare_solvers(t,a,tf,b,label)
plot(t,a,'b-',tf,b,'ro','MarkerSize',3);
xlabel('t'); ylabel(label); grid on;
legend('ode45','ode4','Location','best');
end

function capture(fig,out,name)
% save the rendered MATLAB figure at report resolution.
set(fig,'Position',[100 100 1020 390],'PaperPositionMode','auto');
print(fig,fullfile(out,[name '.png']),'-dpng','-r130');
close(fig);
end

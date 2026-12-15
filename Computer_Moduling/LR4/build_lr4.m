function build_lr4()
% rebuild the three standalone Simulink models from their block diagrams.
root = fileparts(mfilename('fullpath'));
% библиотека предоставл€ет те же блоки, которые доступны в редакторе Simulink.
load_system('simulink');

% task 1: the Clock output represents the independent variable t.
m = 'lr4_scalar';
prepare(m, 'ode45', '2');
% x в первом ќƒ” обозначает аргумент. моделируем его как врем€ x = t.
put(m, 'Sources/Clock', 'Time', [30 95 60 125]);
put(m, 'Math Operations/Math Function', 'Square', [105 30 150 65], 'Operator', 'square');
put(m, 'Math Operations/Gain', 'Negative', [185 31 230 64], 'Gain', '-1');
put(m, 'Math Operations/Math Function', 'Exponential', [265 30 315 65], 'Operator', 'exp');
% два произведени€ формируют x*exp(-x^2) и x*y. дл€ второй ветви ещЄ нужен Gain = 2.
put(m, 'Math Operations/Product', 'Time_times_exp', [355 60 395 105]);
put(m, 'Math Operations/Product', 'Time_times_y', [240 170 280 215]);
put(m, 'Math Operations/Gain', 'Twice_ty', [320 174 365 211], 'Gain', '2');
% первый вход Sum положительный, второй отрицательный. выход Sum равен y'.
put(m, 'Math Operations/Sum', 'Derivative', [445 90 475 145], 'Inputs', '+-');
% интегратор начинает с y(0) = 2 и возвращает текущее y на ветвь обратной св€зи.
put(m, 'Continuous/Integrator', 'State_y', [525 100 565 135], 'InitialCondition', '2');
put(m, 'Sinks/Scope', 'Scope', [620 63 650 93]);
sink(m, 'y', [620 110 710 142]);
% wire принимает источник, приЄмник и номер входа. все источники здесь имеют один выход.
wire(m, 'Time', 'Square', 1); wire(m, 'Square', 'Negative', 1);
wire(m, 'Negative', 'Exponential', 1); wire(m, 'Exponential', 'Time_times_exp', 1);
wire(m, 'Time', 'Time_times_exp', 2); wire(m, 'Time', 'Time_times_y', 1);
wire(m, 'State_y', 'Time_times_y', 2); wire(m, 'Time_times_y', 'Twice_ty', 1);
wire(m, 'Time_times_exp', 'Derivative', 1); wire(m, 'Twice_ty', 'Derivative', 2);
wire(m, 'Derivative', 'State_y', 1); wire(m, 'State_y', 'Scope', 1);
wire(m, 'State_y', 'Log_y', 1);
save_system(m, fullfile(root, [m '.slx']));

% task 2: both equations use the currently available x and y.
% первый проход цикла строит непрерывную систему, второй строит разностную.
for discrete = [false true]
    if discrete
        m = 'lr4_euler';
        prepare(m, 'FixedStepDiscrete', '2');
        set_param(m, 'FixedStep', 'h');
    else
        m = 'lr4_system';
        prepare(m, 'ode45', '2');
    end
    % параметры хран€тс€ внутри SLX и доступны блокам при самосто€тельном открытии модели.
    workspace = get_param(m, 'ModelWorkspace');
    assignin(workspace, 'a', 1);
    assignin(workspace, 'h', 0.1);

    % общие блоки обеих схем вычисл€ют 4*x-y и a*x+2*y.
    put(m, 'Math Operations/Gain', 'Four_x', [90 35 140 65], 'Gain', '4');
    put(m, 'Math Operations/Gain', 'a_times_x', [90 155 140 185], 'Gain', 'a');
    put(m, 'Math Operations/Gain', 'Two_y', [90 215 140 245], 'Gain', '2');
    put(m, 'Math Operations/Sum', 'dx', [195 45 225 90], 'Inputs', '+-');
    put(m, 'Math Operations/Sum', 'dy', [195 169 225 214], 'Inputs', '++');

    names = {'x', 'y'};
    initial = {'-1', '0'};
    % одна и та же последовательность команд строит ветвь x, затем ветвь y.
    for i = 1:2
        name = names{i};
        top = 50 + 125*(i-1);
        state = ['State_' name];
        derivative = ['d' name];
        if discrete
            % unit delay supplies the old state and stores the next state.
            step = ['Step_' name];
            next = ['Next_' name];
            % Gain даЄт приращение h*f. сумматор добавл€ет старое состо€ние.
            put(m, 'Math Operations/Gain', step, [265 top 310 top+30], 'Gain', 'h');
            put(m, 'Math Operations/Sum', next, [350 top 380 top+40], 'Inputs', '++');
            put(m, 'Discrete/Unit Delay', state, [435 top 480 top+35], ...
                'InitialCondition', initial{i}, 'SampleTime', 'h');
            wire(m, derivative, step, 1); wire(m, step, next, 1);
            % на такте k выход пам€ти всЄ ещЄ равен старому состо€нию, вход уже содержит новое.
            wire(m, state, next, 2); wire(m, next, state, 1);
        else
            % continuous integrator converts each derivative to its state.
            % начальное значение относитс€ к выходу интегратора, вход принимает производную.
            put(m, 'Continuous/Integrator', state, [435 top 480 top+35], ...
                'InitialCondition', initial{i});
            wire(m, derivative, state, 1);
        end
        sink(m, name, [555 top 635 top+32]);
        wire(m, state, ['Log_' name], 1);
    end

    % разветвл€ем x и y на обе правые части. сумматоры получают нужные знаки по портам.
    wire(m, 'State_x', 'Four_x', 1); wire(m, 'Four_x', 'dx', 1);
    wire(m, 'State_y', 'dx', 2);
    wire(m, 'State_x', 'a_times_x', 1); wire(m, 'a_times_x', 'dy', 1);
    wire(m, 'State_y', 'Two_y', 1); wire(m, 'Two_y', 'dy', 2);
    % Mux передаЄт Scope обе координаты в одном векторе, сохран€€ оба значени€.
    put(m, 'Signal Routing/Mux', 'States', [560 106 568 157], 'Inputs', '2');
    put(m, 'Sinks/Scope', 'Scope', [610 111 640 146]);
    wire(m, 'State_x', 'States', 1); wire(m, 'State_y', 'States', 2);
    wire(m, 'States', 'Scope', 1);
    save_system(m, fullfile(root, [m '.slx']));
end
end

function prepare(model, solver, stop)
% create a fresh diagram and choose the matching solver mode.
if bdIsLoaded(model)
    % ноль означает закрытие без сохранени€. этот скрипт пересоздаЄт схему.
    close_system(model, 0);
end
new_system(model);
mode = 'Variable-step';
if strcmp(solver, 'FixedStepDiscrete')
    mode = 'Fixed-step';
end
set_param(model, 'SolverType', mode, 'Solver', solver, 'StopTime', stop, ...
    'ReturnWorkspaceOutputs', 'on');
end

function put(model, library, name, position, varargin)
% place a native library block at the given diagram coordinates.
% position задаЄт границы блока на схеме. varargin содержит пары им€-параметр.
add_block(['simulink/' library], [model '/' name], 'Position', position, varargin{:});
end

function sink(model, name, position)
% log values with their time coordinates for comparison on common nodes.
put(model, 'Sinks/To Workspace', ['Log_' name], position, ...
    'VariableName', ['log_' name], 'SaveFormat', 'Structure With Time');
end

function wire(model, source, target, port)
add_line(model, [source '/1'], [target '/' num2str(port)], 'autorouting', 'on');
end

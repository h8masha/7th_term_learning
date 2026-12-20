function build_lr5_sections()
% create one entry model per subtask, using the existing population equations.
root = fileparts(mfilename('fullpath'));
load_system('simulink');
d = [0.215;0.221;0.2395;0.12];
for part = [1 3 4]
    m = sprintf('lr5_1_%d',part);
    fresh(m);
    w = get_param(m,'ModelWorkspace');
    deltas = d;
    modes = zeros(4,1);
    targets = 3*ones(4,1);
    if part == 3
        deltas = repmat(d,2,1);
        modes = ones(8,1);
        targets = [2*ones(4,1);3*ones(4,1)];
    elseif part == 4
        deltas = repmat(d,3,1);
        modes = [zeros(4,1);ones(8,1)];
        targets = [3*ones(4,1);2*ones(4,1);3*ones(4,1)];
    end
    assignin(w,'delta_values',deltas);
    assignin(w,'mode_values',modes);
    assignin(w,'target_values',targets);
    assignin(w,'T_values',2*ones(size(deltas)));
    assignin(w,'initial_x1',4);
    assignin(w,'initial_x2',2.5);
    set_param(m,'StopTime','240','Solver','ode45','RelTol','1e-9', ...
        'AbsTol','1e-11','MaxStep','0.2');
    % X1 and X2 now feed the plots directly from the integrator outputs.
    add_lr5_population_blocks(m);
    if part == 4
        paired_plot(m,'X1','X2',1040,195);
    else
        scope(m,'X1_over_time','X1',100);
        scope(m,'X2_over_time','X2',360);
        if part == 3
            scope(m,'U2_over_time','Enable_control',465);
        end
    end
    % name u2 once, after all of its display branches are connected.
    ports = get_param([m '/Enable_control'],'PortHandles');
    set_param(ports.Outport(1),'Name','u2');
    save_system(m,fullfile(root,[m '.slx']));
end

% four deltas at two precisions are updated inside one fixed-step model.
m = 'lr5_1_2';
fresh(m);
w = get_param(m,'ModelWorkspace');
assignin(w,'delta_values',[d;d]);
assignin(w,'digits_values',[2*ones(4,1);15*ones(4,1)]);
assignin(w,'h',0.1);
set_param(m,'StopTime','240','SolverType','Fixed-step', ...
    'Solver','FixedStepDiscrete','FixedStep','h');
add_block('simulink/Discrete/Unit Delay',[m '/Previous_state'], ...
    'Position',[105 120 175 165],'SampleTime','h', ...
    'InitialCondition','[4*ones(8,1);2.5*ones(8,1)]');
constant(m,'Delta','delta_values',[100 205 180 235]);
constant(m,'Digits','digits_values',[100 255 180 285]);
constant(m,'Step','h',[100 305 180 335]);
body = fileread(fullfile(root,'lr5_rk4_step.m'));
function_block(m,'RK4_then_round',[265 115 380 265],body);
connect(m,'Previous_state',1,'RK4_then_round',1);
connect(m,'Delta',1,'RK4_then_round',2);
connect(m,'Digits',1,'RK4_then_round',3);
connect(m,'Step',1,'RK4_then_round',4);
connect(m,'RK4_then_round',1,'Previous_state',1);
plot_block(m,'Phase_by_precision',[500 115 675 170]);
connect(m,'Previous_state',1,'Phase_by_precision',1);
save_system(m,fullfile(root,[m '.slx']));

% apply the characteristic element by element to the range shown in Constant.
m = 'lr5_2_vector';
fresh(m);
set_param(m,'StopTime','1','SolverType','Fixed-step', ...
    'Solver','FixedStepDiscrete','FixedStep','1');
constant(m,'Input_vector','(-5:0.25:5)''',[75 112 205 152]);
body = sprintf(['function y = f(u)\n' ...
    '%% apply the formula independently to every element of the input vector.\n' ...
    'y = (5*u.^2+4)./(2*u.^2+3*u+4);\nend\n']);
function_block(m,'Static_characteristic',[265 112 425 152],body);
add_block('simulink/Sinks/Display',[m '/Output_vector'], ...
    'Position',[500 90 675 240]);
connect(m,'Input_vector',1,'Static_characteristic',1);
connect(m,'Static_characteristic',1,'Output_vector',1);
paired_plot(m,'Input_vector','Static_characteristic',460,255);
save_system(m,fullfile(root,[m '.slx']));
end

function fresh(m)
if bdIsLoaded(m)
    close_system(m,0);
end
new_system(m);
set_param(m,'ReturnWorkspaceOutputs','on');
end

function constant(m,name,value,pos)
add_block('simulink/Sources/Constant',[m '/' name], ...
    'Position',pos,'Value',value);
end

function function_block(m,name,pos,body)
% embed the calculation as a MATLAB Function block in the saved SLX.
path = [m '/' name];
add_block('simulink/User-Defined Functions/MATLAB Function',path,'Position',pos);
machine = sfroot;
chart = machine.find('-isa','Stateflow.EMChart','Path',path);
chart.Script = body;
end

function scope(m,name,source,y)
path = [m '/' name];
add_block('simulink/Sinks/Scope',path,'Position',[1090 y-20 1160 y+20]);
connect(m,source,1,name,1);
cfg = get_param(path,'ScopeConfiguration');
cfg.OpenAtSimulationStart = true;
end

function paired_plot(m,left,right,x,y)
% keep the two vectors in the order expected by the plotting block.
add_block('simulink/Signal Routing/Mux',[m '/Plot_inputs'], ...
    'Inputs','2','Position',[x y x+5 y+50]);
connect(m,left,1,'Plot_inputs',1);
connect(m,right,1,'Plot_inputs',2);
plot_block(m,'Plot_after_run',[x+65 y x+220 y+50]);
connect(m,'Plot_inputs',1,'Plot_after_run',1);
end

function plot_block(m,name,pos)
add_block('simulink/User-Defined Functions/Level-2 MATLAB S-Function', ...
    [m '/' name],'Position',pos,'FunctionName','lr5_plot_sink');
end

function connect(m,src,sp,dst,dp)
add_line(m,[src '/' num2str(sp)],[dst '/' num2str(dp)],'autorouting','on');
end

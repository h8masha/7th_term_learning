function build_lr5_sweep()
% build a vector model whose lanes are independent scalar experiments.
root = fileparts(mfilename('fullpath'));
load_system('simulink');
m = 'lr5_sweep';
if bdIsLoaded(m)
    close_system(m,0);
end
new_system(m);
w = get_param(m,'ModelWorkspace');
d = [0.215;0.221;0.2395;0.12];
% lanes 1-4 are natural, 5-12 compare targets, 13-15 compare T.
assignin(w,'delta_values',[d;d;d;repmat(d(1),3,1)]);
assignin(w,'mode_values',[zeros(4,1);ones(11,1)]);
assignin(w,'target_values',[3*ones(4,1);2*ones(4,1);3*ones(7,1)]);
assignin(w,'T_values',[2*ones(12,1);0.5;2;8]);
assignin(w,'initial_x1',4);
assignin(w,'initial_x2',2.5);
assignin(w,'phase_case',4);
set_param(m,'ReturnWorkspaceOutputs','on','StopTime','240','Solver','ode45', ...
    'RelTol','1e-9','AbsTol','1e-11','MaxStep','0.2');
% share the visible equations with the individual experiments.
add_lr5_population_blocks(m);
set_param(m,'Location',[40 40 1440 890],'ZoomFactor','85');
b(m,'Sources/Constant','T_values',[940 620 1030 660],'Value','T_values');
% each scope displays the components of its signal as separate curves.
names = {'X1_all','X2_all','U2_all','T_all'};
sources = {'X1','X2','Enable_control','T_values'};
levels = [100 360 495 640];
logs = {'sweep_x1','sweep_x2','sweep_u2','sweep_T'};
for i = 1:numel(names)
    y = levels(i);
    b(m,'Sinks/Scope',names{i},[1110 y-16 1160 y+16]);
    b(m,'Sinks/To Workspace',logs{i},[1240 y-52 1350 y-22], ...
        'ShowName','off','VariableName',logs{i},'SaveFormat','Structure With Time');
    line(m,sources{i},1,names{i},1);
    line(m,sources{i},1,logs{i},1);
end
% expose the last three lanes separately for the time-constant comparison.
subset = [2 3];
scope = {'X2_T_comparison','U2_T_comparison'};
for i = 1:2
    y = levels(i+1) + 50;
    name = ['T_group_' num2str(i)];
    b(m,'Signal Routing/Selector',name,[1125 y-13 1195 y+13], ...
        'InputPortWidth','length(delta_values)', ...
        'Indices','max(1,length(delta_values)-2):length(delta_values)');
    b(m,'Sinks/Scope',scope{i},[1295 y-13 1345 y+13]);
    line(m,sources{subset(i)},1,name,1);
    line(m,name,1,scope{i},1);
end
% select the same experiment from each state vector for the XY display.
for i = 1:2
    y = 125+70*i;
    name = ['Phase_select_x' num2str(i)];
    b(m,'Signal Routing/Selector',name,[1110 y-15 1210 y+15], ...
        'InputPortWidth','length(delta_values)','Indices','phase_case');
    line(m,sources{i},1,name,1);
end
b(m,'Sinks/XY Graph','Phase_selected',[1290 205 1360 255], ...
    'xmin','0','xmax','105','ymin','0','ymax','25');
line(m,'Phase_select_x1',1,'Phase_selected',1);
line(m,'Phase_select_x2',1,'Phase_selected',2);
for name = {'X1_all','X2_all'}
    config = get_param([m '/' name{1}],'ScopeConfiguration');
    config.OpenAtSimulationStart = true;
end
% name u2 once, after all of its display branches are connected.
ports = get_param([m '/Enable_control'],'PortHandles');
set_param(ports.Outport(1),'Name','u2');
save_system(m,fullfile(root,[m '.slx']));
end

function b(m,lib,name,pos,varargin)
% copy a standard Simulink block and configure its expression.
add_block(['simulink/' lib],[m '/' name],'Position',pos,varargin{:});
end

function line(m,source,out,dest,in)
% connect named signal ports with routed lines.
add_line(m,[source '/' num2str(out)],[dest '/' num2str(in)],'autorouting','on');
end

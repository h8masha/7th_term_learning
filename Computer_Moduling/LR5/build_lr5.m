function build_lr5()
% create editable Simulink models from standard library blocks.
% locate the folder containing this file, regardless of the current MATLAB folder.
root = fileparts(mfilename('fullpath'));
load_system('simulink');

% part 1: the mode parameter switches between natural and controlled dynamics.
m = 'lr5_population';
fresh_model(m);
% put the four experiment settings into the model so the SLX opens standalone.
w = get_param(m,'ModelWorkspace');
assignin(w,'delta',0.215);
assignin(w,'target',3);
assignin(w,'T',2);
assignin(w,'mode',1);
% each integrator outputs the current population and accepts its derivative.
block(m,'Continuous/Integrator','X1',[40 65 75 100],'InitialCondition','4');
block(m,'Continuous/Integrator','X2',[40 220 75 255],'InitialCondition','2.5');
% Fcn receives a vector. u(1) represents prey and u(2) represents predators.
block(m,'Signal Routing/Mux','Pair',[130 115 138 194],'Inputs','2');
block(m,'User-Defined Functions/Fcn','Interaction',[180 131 315 171], ...
    'Expr','u(1)*u(2)/(1+0.4*u(1))');
% pass the populations together with B as the third component u(3).
block(m,'Signal Routing/Mux','States_and_B',[355 84 363 225],'Inputs','3');
block(m,'User-Defined Functions/Fcn','Prey_rate',[410 75 540 115], ...
    'Expr','u(1)-u(3)-0.01*u(1)^2');
block(m,'User-Defined Functions/Fcn','Predator_rate',[410 201 540 241], ...
    'Expr','-u(2)+u(3)-delta*u(2)^2');
% build psi = x2-target, then multiply psi by -1/T.
block(m,'Sources/Constant','Target',[410 329 465 359],'Value','target');
block(m,'Math Operations/Sum','Error',[565 322 595 372],'Inputs','+-');
block(m,'Math Operations/Gain','Error_feedback',[635 327 705 365],'Gain','-1/T');
% subtract the natural predator rate to obtain u2 = -psi/T-f2.
block(m,'Math Operations/Sum','Regulator',[750 270 780 320],'Inputs','+-');
% mode zero removes the control signal. mode one passes it to the plant.
block(m,'Math Operations/Gain','Enable_control',[820 274 890 310],'Gain','mode');
block(m,'Math Operations/Sum','Total_predator_rate',[930 208 960 258],'Inputs','++');
% the viewer and logger observe signals without changing the model dynamics.
block(m,'Sinks/Scope','States',[215 21 245 54]);
open_scope(m,'States');
log_block(m,'Population_log','pop_log',[290 22 365 53]);
log_block(m,'Control_log','control_log',[925 330 1010 366]);
block(m,'Sinks/Scope','Control_u2',[1050 325 1090 365]);
open_scope(m,'Control_u2');
block(m,'Sinks/XY Graph','Phase_x1_x2',[290 78 340 115], ...
    'xmin','0','xmax','4.5','ymin','2.3','ymax','3.15');

% shared interaction enters prey losses and predator gains with different signs.
wire(m,'X1','Pair',1); wire(m,'X2','Pair',2);
% the mux order must match the indices used in the Fcn expression.
wire(m,'Pair','Interaction',1);
wire(m,'X1','States_and_B',1); wire(m,'X2','States_and_B',2);
wire(m,'Interaction','States_and_B',3);
wire(m,'States_and_B','Prey_rate',1); wire(m,'States_and_B','Predator_rate',1);
% return the computed prey derivative to the input of the prey integrator.
wire(m,'Prey_rate','X1',1);

% regulator inverts the natural predator rate and adds error feedback.
wire(m,'X2','Error',1); wire(m,'Target','Error',2);
wire(m,'Error','Error_feedback',1); wire(m,'Error_feedback','Regulator',1);
wire(m,'Predator_rate','Regulator',2); wire(m,'Regulator','Enable_control',1);
wire(m,'Predator_rate','Total_predator_rate',1);
wire(m,'Enable_control','Total_predator_rate',2); wire(m,'Total_predator_rate','X2',1);
wire(m,'Pair','States',1); wire(m,'Pair','Population_log',1);
wire(m,'Enable_control','Control_log',1);
wire(m,'Enable_control','Control_u2',1);
wire(m,'X1','Phase_x1_x2',1); wire(m,'X2','Phase_x1_x2',2);
% select adaptive ode45 and cap its step so the time series is resolved.
set_param(m,'StopTime','240','Solver','ode45','RelTol','1e-9','AbsTol','1e-11','MaxStep','0.2');
save_system(m,fullfile(root,[m '.slx']));

% part 2: the three required blocks compute a static input-output relation.
m = 'lr5_static';
fresh_model(m);
% use u = -1 as the opening example, for which the output must be 3.
block(m,'Sources/Constant','Input',[45 75 100 110],'Value','-1');
block(m,'User-Defined Functions/Fcn','Characteristic',[160 73 330 111], ...
    'Expr','(5*u^2+4)/(2*u^2+3*u+4)');
block(m,'Sinks/Display','Display',[400 72 475 110]);
% the additional sink exports the same output value for the table.
log_block(m,'Output_log','static_log',[400 132 475 164]);
wire(m,'Input','Characteristic',1);
wire(m,'Characteristic','Display',1); wire(m,'Characteristic','Output_log',1);
% the static model has no integrators or state. one short discrete run is enough.
set_param(m,'StopTime','1','SolverType','Fixed-step','Solver','FixedStepDiscrete','FixedStep','1');
save_system(m,fullfile(root,[m '.slx']));
build_lr5_sweep();
end

function fresh_model(m)
% discard the loaded diagram only when explicitly rebuilding the models.
if bdIsLoaded(m)
    close_system(m,0);
end
new_system(m);
set_param(m,'ReturnWorkspaceOutputs','on');
end

function block(m,library,name,position,varargin)
% position describes the rectangle in the editor, not model parameters.
% the first path names the library block. the second names its model copy.
add_block(['simulink/' library],[m '/' name],'Position',position,varargin{:});
end

function log_block(m,name,variable,position)
block(m,'Sinks/To Workspace',name,position, ...
    'VariableName',variable,'SaveFormat','Structure With Time');
end

function wire(m,source,destination,port)
% first output of source goes to the selected destination input.
add_line(m,[source '/1'],[destination '/' num2str(port)],'autorouting','on');
end




function open_scope(m,name)
% show the time plot automatically when the model runs.
config = get_param([m '/' name],'ScopeConfiguration');
config.OpenAtSimulationStart = true;
end

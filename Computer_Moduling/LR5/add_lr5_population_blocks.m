function add_lr5_population_blocks(m)
% put the complete vector equations on the same sheet as the displays.
% each row of the parameter vectors describes a separate experiment.
set_param(m,'Location',[60 60 1360 820],'ZoomFactor','90');
stateColor = '[0.82 0.91 1]';
plantColor = '[0.84 0.95 0.88]';
controlColor = '[1 0.91 0.74]';
% integrator outputs are x1 and x2. Their inputs are the two derivatives.
place(m,'Continuous/Integrator','X1',[930 75 980 125], ...
    'InitialCondition','initial_x1*ones(size(delta_values))','BackgroundColor',stateColor);
place(m,'Continuous/Integrator','X2',[930 335 980 385], ...
    'InitialCondition','initial_x2*ones(size(delta_values))','BackgroundColor',stateColor);

% both populations interact through B = x1*x2/(1 + 0.4*x1).
place(m,'Math Operations/Gain','Alpha_x1',[140 235 200 275],'Gain','0.4');
place(m,'Sources/Constant','One',[150 290 190 320],'Value','1');
place(m,'Math Operations/Sum','Denominator',[265 253 300 303], ...
    'IconShape','rectangular','Inputs','++');
place(m,'Math Operations/Product','Interaction',[385 175 435 255], ...
    'Inputs','**/','Multiplication','Element-wise(.*)','BackgroundColor',plantColor);

% multiply each population by itself, then apply its competition coefficient.
place(m,'Math Operations/Product','X1_squared',[140 95 190 145], ...
    'Inputs','**','Multiplication','Element-wise(.*)');
place(m,'Math Operations/Gain','Prey_competition',[245 100 335 140],'Gain','0.01');
place(m,'Math Operations/Product','X2_squared',[140 355 190 405], ...
    'Inputs','**','Multiplication','Element-wise(.*)');
place(m,'Math Operations/Gain','Predator_competition',[245 360 350 400], ...
    'Gain','delta_values','Multiplication','Element-wise(K.*u)');

% the signs reproduce dx1 = x1 - B - 0.01*x1^2 and f2 = -x2 + B - delta*x2^2.
place(m,'Math Operations/Sum','Prey_rate',[550 70 590 130], ...
    'IconShape','rectangular','Inputs','+--','BackgroundColor',plantColor);
place(m,'Math Operations/Sum','Predator_rate',[550 330 590 390], ...
    'IconShape','rectangular','Inputs','-+-','BackgroundColor',plantColor);

% the desired rate is -(x2-target)/T. Subtract f2 to obtain the control.
place(m,'Sources/Constant','Target_values',[180 492 295 528],'Value','target_values');
place(m,'Math Operations/Sum','Error',[345 440 380 490], ...
    'IconShape','rectangular','Inputs','+-','BackgroundColor',controlColor);
place(m,'Math Operations/Gain','Error_feedback',[435 445 540 485], ...
    'Gain','-1./T_values','Multiplication','Element-wise(K.*u)','BackgroundColor',controlColor);
place(m,'Math Operations/Sum','Regulator',[650 440 685 490], ...
    'IconShape','rectangular','Inputs','+-','BackgroundColor',controlColor);
place(m,'Math Operations/Gain','Enable_control',[735 445 835 485], ...
    'Gain','mode_values','Multiplication','Element-wise(K.*u)','BackgroundColor',controlColor);
place(m,'Math Operations/Sum','Total_predator_rate',[865 335 900 385], ...
    'IconShape','rectangular','Inputs','++','BackgroundColor',plantColor);

% loop the two state signals around the sheet, with branches to each formula.
route(m,'X1',[1015 100;1015 35;50 35;50 255],'Alpha_x1',1);
route(m,'X2',[1015 360;1015 570;95 570;95 215],'Interaction',2);
branch(m,50,'Interaction',1);
route(m,[525 35],[525 80],'Prey_rate',1);
branch(m,95,'Predator_rate',1);
branch(m,95,'Error',1);
branch(m,50,'X1_squared',1);
branch(m,50,'X1_squared',2);
branch(m,95,'X2_squared',1);
branch(m,95,'X2_squared',2);
wire(m,'Alpha_x1','Denominator',1);
wire(m,'One','Denominator',2);
wire(m,'Denominator','Interaction',3);
wire(m,'X1_squared','Prey_competition',1);
wire(m,'X2_squared','Predator_competition',1);
route(m,'Interaction',[500 215;500 100],'Prey_rate',2);
route(m,[500 215],[500 360],'Predator_rate',2);
wire(m,'Prey_competition','Prey_rate',3);
wire(m,'Predator_competition','Predator_rate',3);
wire(m,'Prey_rate','X1',1);

% construct u2 and add it to the natural rate of the predators.
wire(m,'Target_values','Error',2);
wire(m,'Error','Error_feedback',1);
wire(m,'Error_feedback','Regulator',1);
wire(m,'Regulator','Enable_control',1);
route(m,'Predator_rate',[750 360;750 350],'Total_predator_rate',1);
route(m,[620 360],[620 480],'Regulator',2);
route(m,'Enable_control',[850 465;850 370],'Total_predator_rate',2);
wire(m,'Total_predator_rate','X2',1);
set_param([m '/Total_predator_rate'],'NamePlacement','alternate');
% label intermediate quantities as they appear in the report.
label(m,'Interaction','B');
label(m,'Prey_rate','dx1/dt');
label(m,'Predator_rate','f2');
end

function branch(m,x,destination,port)
% a horizontal branch starts where the vertical state line meets the input row.
to = get_param([m '/' destination],'PortHandles');
last = get_param(to.Inport(port),'Position');
add_line(m,[x last(2);last]);
end

function route(m,source,bends,destination,port)
% a coordinate starts a branch on an existing feedback line.
if ischar(source)
    from = get_param([m '/' source],'PortHandles');
    source = get_param(from.Outport(1),'Position');
end
to = get_param([m '/' destination],'PortHandles');
last = get_param(to.Inport(port),'Position');
add_line(m,[source;bends;last]);
end

function place(m,library,name,pos,varargin)
add_block(['simulink/' library],[m '/' name],'Position',pos,varargin{:});
set_param([m '/' name],'ShowName','on');
end

function wire(m,source,destination,port)
add_line(m,[source '/1'],[destination '/' num2str(port)],'autorouting','on');
end

function label(m,source,signal)
lines = get_param([m '/' source],'LineHandles');
set_param(lines.Outport(1),'Name',signal);
end

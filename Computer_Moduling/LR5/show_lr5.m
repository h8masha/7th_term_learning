function show_lr5()
% open the first-part figures and compare complete parameter sweeps.
root = fileparts(mfilename('fullpath'));
out = fullfile(root,'results');
if ~exist(fullfile(out,'delta_4_target_2_control.csv'),'file')
    run_lr5();
end
deltas = [0.215 0.221 0.2395 0.12];
targets = [2 3];
timescales = [0.5 2 8];
labels = arrayfun(@(v) sprintf('delta = %g',v),deltas,'UniformOutput',false);
model = 'lr5_population';
load_system(fullfile(root,[model '.slx']));
% use temporary simulation overrides, leaving model workspace values intact.
names = {'delta','mode','target','T'};
w = get_param(model,'ModelWorkspace');
original = cellfun(@(name) evalin(w,name),names,'UniformOutput',false);
restore = onCleanup(@() set_values(w,names,original)); %#ok<NASGU>
settings = {'StopTime','240','StartTime','0'};
natural = figure('Name','LR5 - all deltas without control','Position',[80 80 1100 680]);
precision = figure('Name','LR5 - precision sweep','Position',[80 80 1100 560]);
control = figure('Name','LR5 - all controlled runs','Position',[80 80 1100 680]);
colors = lines(numel(deltas));
for i = 1:numel(deltas)
    values = {deltas(i),0,3,2};
    set_values(w,names,values);
    result = sim(model,settings{:});
    sig = result.get('pop_log');
    z = sig.signals.values;
    figure(natural);
    trace(2,2,1,sig.time,z(:,1),colors(i,:),'-',labels{i},'t','x1');
    trace(2,2,2,sig.time,z(:,2),colors(i,:),'-',labels{i},'t','x2');
    trace(2,2,3,z(:,1),z(:,2),colors(i,:),'-',labels{i},'x1','x2');
    p = csvread(fullfile(out,sprintf('delta_%d_precision.csv',i)));
    figure(precision);
    trace(1,2,1,p(:,2),p(:,3),colors(i,:),'-',labels{i},'x1','x2 (15 digits)');
    trace(1,2,2,p(:,4),p(:,5),colors(i,:),'.',labels{i},'x1','x2 (2 digits)');
    figure(control);
    for j = 1:numel(targets)
        d = csvread(fullfile(out,sprintf('delta_%d_target_%d_control.csv',i,j)));
        description = sprintf('%s, target %g',labels{i},targets(j));
        styles = {'-','--'};
        style = styles{j};
        trace(2,2,1,d(:,1),d(:,2),colors(i,:),style,description,'t','x1');
        trace(2,2,2,d(:,1),d(:,3),colors(i,:),style,description,'t','x2');
        trace(2,2,3,d(:,2),d(:,3),colors(i,:),style,description,'x1','x2');
        trace(2,2,4,d(:,1),d(:,4),colors(i,:),style,description,'t','u2');
    end
end
% compare time constants in identical closed-loop conditions and verify x2.
sweep = figure('Name','LR5 - changing T','Position',[80 80 1100 560]);
metrics = zeros(numel(timescales),3);
for i = 1:numel(timescales)
    T = timescales(i);
    set_values(w,names,{0.215,1,3,T});
    result = sim(model,settings{:});
    pop = result.get('pop_log');
    act = result.get('control_log');
    x2 = pop.signals.values(:,2);
    assert(max(abs(x2-(3-0.5*exp(-pop.time/T)))) < 1e-6);
    % time to reduce the initial error to 5 percent follows from exp(-t/T).
    metrics(i,:) = [T,-T*log(0.05),max(abs(act.signals.values))];
    label = sprintf('T = %g',T);
    trace(1,2,1,pop.time,x2,colors(i,:),'-',label,'t','x2');
    xlim([0 32]);
    trace(1,2,2,act.time,act.signals.values,colors(i,:),'-',label,'t','u2');
    xlim([0 32]);
end
fprintf('T       5%% error time       peak abs(u2)\n');
disp(metrics);
dlmwrite(fullfile(out,'T_sweep.csv'),metrics,'precision','%.17g');
figures = [natural precision control sweep];
files = {'all_deltas_natural','all_deltas_precision','all_controlled','T_sweep'};
for i = 1:numel(figures)
    set(figures(i),'PaperPositionMode','auto');
    print(figures(i),fullfile(out,files{i}),'-dpng','-r120');
end
% open the detailed panels, including the comparison with and without control.
for i = 1:numel(deltas)
    label = labels{i};
    f = figure('Name',['LR5 - ' label],'Position',[100 100 1260 580]);
    subplot(1,2,1); image(imread(fullfile(out,sprintf('delta_%d_precision.png',i))));
    axis image off;
    subplot(1,2,2); image(imread(fullfile(out,sprintf('delta_%d_control.png',i))));
    axis image off;
end
fprintf('LR5 FIGURES VERIFIED\n');
end

function trace(rows,cols,index,x,y,color,style,label,xname,yname)
% keep comparable curves on the same pair of axes and identify each run.
subplot(rows,cols,index);
hold on;
plot(x,y,style,'Color',color,'DisplayName',label,'LineWidth',1.25);
grid on;
xlabel(xname);
ylabel(yname);
% refresh all entries explicitly for R2015b.
curves = flipud(findobj(gca,'Type','line'));
labels = arrayfun(@(c) get(c,'DisplayName'),curves,'UniformOutput',false);
legend(curves,labels,'Location','best','FontSize',8);
end

function set_values(w,names,values)
% write each scalar to the model workspace used by the blocks.
for i = 1:numel(names)
    assignin(w,names{i},values{i});
end
end

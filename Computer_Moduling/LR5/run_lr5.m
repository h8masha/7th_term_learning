function run_lr5()
% reproduce the experiments and save the data shown in the report.
root = fileparts(mfilename('fullpath'));
% keep generated images and numeric records together in the results folder.
out = fullfile(root,'results');
if ~exist(out,'dir')
    mkdir(out);
end
m = 'lr5_population';
s = 'lr5_static';
load_system(fullfile(root,[m '.slx']));
load_system(fullfile(root,[s '.slx']));
% export the actual model diagrams using the Simulink print interface.
print(['-s' m],'-dpng','-r155',fullfile(out,'population_scheme.png'));
print(['-s' s],'-dpng','-r155',fullfile(out,'static_scheme.png'));
w = get_param(m,'ModelWorkspace');
parameters = {'delta','target','T','mode'};
original = cellfun(@(name) evalin(w,name),parameters,'UniformOutput',false);
restore = onCleanup(@() restore_parameters(w,parameters,original)); %#ok<NASGU>
deltas = [0.215 0.221 0.2395 0.12];
% choose two fixed levels to reveal the effect on the unregulated prey population.
targets = [2 3];
initial = [4;2.5];
stop = 240;
step = 0.1;
% use exactly the same uniform time grid for both precision settings.
times = (0:step:stop)';
% natural summary: delta, two end states and two ranges over the final interval.
summary = zeros(numel(deltas),5);
% record one result per delta-target pair, including accuracy and control effort.
control = zeros(numel(deltas)*numel(targets),9);
equilibria = [];
row = 0;
assignin(w,'mode',0);
assignin(w,'T',2);

for i = 1:numel(deltas)
    delta = deltas(i);
    assignin(w,'delta',delta);
    assignin(w,'mode',0);
    simout = sim(m);
    % retrieve the two states as a matrix whose rows share one Simulink time.
    logged = simout.get('pop_log');
    naturalTime = logged.time;
    natural = logged.signals.values;
    assert(all(natural(:)>0));
    assert(norm(natural(1,:)'-initial,inf)<1e-12);
    % measure the remaining oscillation range on the interval t = 200 to 240.
    late = naturalTime >= 200;
    summary(i,:) = [delta natural(end,:) ...
        max(natural(late,:),[],1)-min(natural(late,:),[],1)];

    % solve the positive nullcline intersection as a cubic polynomial.
    % delta*(1-.01*x)*(1+.4*x)^2 = .6*x-1 at a positive equilibrium.
    polynomial = delta*[-0.0016 0.152 0.79 1] + [0 0 -0.6 1];
    candidates = roots(polynomial);
    for j = 1:numel(candidates)
        x = real(candidates(j));
        if abs(imag(candidates(j))) > 1e-9 || x <= 0
            continue
        end
        y = (x/(1+0.4*x)-1)/delta;
        if y <= 0
            continue
        end
        % analytic Jacobian of the natural model at the equilibrium.
        interactionX = y/(1+0.4*x)^2;
        interactionY = x/(1+0.4*x);
        J = [1-interactionX-0.02*x, -interactionY; ...
            interactionX, -1+interactionY-2*delta*y];
        % these local eigenvalues describe growth, decay and oscillation.
        eigsAtPoint = eig(J);
        assert(norm(rate([x;y],delta),inf)<1e-9);
        equilibria(end+1,:) = [delta x y real(eigsAtPoint(1)) imag(eigsAtPoint(1)) ...
            real(eigsAtPoint(2)) imag(eigsAtPoint(2))]; %#ok<AGROW>
    end

    % compare arithmetic at identical steps, rounding accepted states only.
    fine = rounded_rk4(times,initial,delta,15);
    coarse = rounded_rk4(times,initial,delta,2);
    checkTime = times <= 10;
    % compare early high-precision values on matching times against ode45.
    onGrid = interp1(naturalTime,natural,times(checkTime),'pchip');
    difference = abs(fine(checkTime,:)-onGrid);
    assert(max(difference(:)) < 0.005);
    prefix = sprintf('delta_%d',i);
    fig = figure('Visible','off');
    % place the time traces, the natural phase curve and both precision runs together.
    subplot(2,2,1); plot(naturalTime,natural); grid on;
    xlabel('t'); ylabel('Population'); title(sprintf('Natural dynamics: delta = %g',delta));
    legend('x1','x2','Location','best');
    subplot(2,2,2); phase_pair(natural,'Natural dynamics');
    subplot(2,2,3); phase_pair(fine,'RK4, 15 significant digits');
    subplot(2,2,4); phase_pair(coarse,'RK4, 2 significant digits');
    capture(fig,out,[prefix '_precision']);
    write_data(fullfile(out,[prefix '_precision.csv']),[times fine coarse]);

    % repeat the same initial conditions with two predator targets.
    assignin(w,'mode',1);
    fig = figure('Visible','off');
    subplot(2,2,1); plot(naturalTime,natural(:,2),'k--'); hold on; grid on;
    xlabel('t'); ylabel('x2'); title(sprintf('Predators: delta = %g',delta));
    subplot(2,2,2); plot(natural(:,1),natural(:,2),'k--'); hold on; grid on;
    xlabel('x1'); ylabel('x2'); title('Phase trajectories');
    subplot(2,2,3); plot(naturalTime,natural(:,1),'k--'); hold on; grid on;
    xlabel('t'); ylabel('x1'); title('Prey');
    subplot(2,2,4); hold on; grid on;
    xlabel('t'); ylabel('u2'); title('Control signal');
    for j = 1:numel(targets)
        target = targets(j);
        assignin(w,'target',target);
        simout = sim(m);
        pop = simout.get('pop_log');
        act = simout.get('control_log');
        t = pop.time;
        z = pop.signals.values;
        % psi' = -psi/T has the exact exponential solution used for verification.
        exact = target+(initial(2)-target)*exp(-t/2);
        err = max(abs(z(:,2)-exact));
        assert(err < 1e-6 && all(z(:)>0));
        row = row+1;
        % store endpoint and peak input so both accuracy and intervention can be discussed.
        control(row,:) = [delta target natural(end,:) z(end,:) ...
            abs(z(end,2)-target) max(abs(act.signals.values)) err];
        subplot(2,2,1); plot(t,z(:,2));
        subplot(2,2,2); plot(z(:,1),z(:,2));
        subplot(2,2,3); plot(t,z(:,1));
        subplot(2,2,4); plot(act.time,act.signals.values);
        write_data(fullfile(out,sprintf('%s_target_%d_control.csv',prefix,j)),[t z act.signals.values]);
    end
    for j = 1:3
        subplot(2,2,j);
        legend('Without control','Target 2','Target 3','Location','best');
    end
    subplot(2,2,4); legend('Target 2','Target 3','Location','best');
    capture(fig,out,[prefix '_control']);
end
write_data(fullfile(out,'natural_summary.csv'),summary);
write_data(fullfile(out,'control_summary.csv'),control);
write_data(fullfile(out,'equilibria.csv'),equilibria);

% read the actual Simulink output for each test input.
u = (-5:0.25:5)';
y = zeros(size(u));
for i = 1:numel(u)
    set_param([s '/Input'],'Value',sprintf('%.15g',u(i)));
    data = sim(s);
    % select the final logged output from the actual Simulink run.
    signal = data.get('static_log');
    y(i) = signal.signals.values(end);
end
set_param([s '/Input'],'Value','-1');
% vector operators apply the independent algebraic check to every input.
expected = (5*u.^2+4)./(2*u.^2+3*u+4);
assert(max(abs(y-expected))<1e-12);
% persist the original Simulink readings before plotting.
write_data(fullfile(out,'static_values.csv'),[u y]);
fig = figure('Visible','off');
plot(u,y,'o-','LineWidth',1.2,'MarkerSize',4); grid on;
xlabel('u'); ylabel('f(u)'); title('Static characteristic from Simulink');
capture(fig,out,'static_curve');
fprintf('delta    natural x1     natural x2      late range x1   late range x2\n');
disp(summary);
fprintf('delta    target    natural x1 x2    controlled x1 x2    final error    peak |u2|    max check error\n');
disp(control);
fprintf('LR5 VERIFIED\n');
end

function z = rounded_rk4(t,initial,delta,digits)
% run the same RK4 formula and round each accepted state before reusing it.
z = zeros(numel(t),2);
z(1,:) = significant(initial,digits)';
for k = 1:numel(t)-1
    h = t(k+1)-t(k);
    x = z(k,:)';
    % first slope at the old state, two middle slopes, then the end slope.
    k1 = rate(x,delta);
    k2 = rate(x+h*k1/2,delta);
    k3 = rate(x+h*k2/2,delta);
    k4 = rate(x+h*k3,delta);
    % combine the slopes with standard RK4 weights to get the accepted step.
    next = x+h*(k1+2*k2+2*k3+k4)/6;
    assert(all(isfinite(next)) && all(next>=0));
    % round this state before it becomes the next iteration's starting value.
    z(k+1,:) = significant(next,digits)';
end
end

function rounded = significant(value,digits)
% count digits relative to the magnitude. zero stays zero.
rounded = value;
nonzero = value ~= 0;
% the power of ten shifts the last retained significant digit to the units place.
scale = 10.^(digits-1-floor(log10(abs(value(nonzero)))));
rounded(nonzero) = round(value(nonzero).*scale)./scale;
end

function dx = rate(z,delta)
% share one interaction value between the prey and predator equations.
x = z(1);
y = z(2);
b = x*y/(1+0.4*x);
dx = [x-b-0.01*x^2; -y+b-delta*y^2];
end

function phase_pair(z,caption)
plot(z(:,1),z(:,2),'b-'); hold on;
plot(z(1,1),z(1,2),'go','MarkerFaceColor','g');
plot(z(end,1),z(end,2),'rs','MarkerFaceColor','r');
grid on; xlabel('x1'); ylabel('x2'); title(caption);
end

function capture(fig,out,name)
% export the actual MATLAB figure at report resolution.
set(fig,'Position',[100 100 1050 630],'PaperPositionMode','auto');
print(fig,fullfile(out,[name '.png']),'-dpng','-r125');
close(fig);
end

function write_data(file,values)
% preserve calculated precision so the 15-digit run can be inspected later.
dlmwrite(file,values,'delimiter',',','precision','%.17g');
end

function restore_parameters(w,names,values)
% preserve the interactive settings after the scripted experiments.
for i = 1:numel(names)
    assignin(w,names{i},values{i});
end
end

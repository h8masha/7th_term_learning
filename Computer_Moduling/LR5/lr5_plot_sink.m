function lr5_plot_sink(block)
% collect Simulink signals and open the relevant plots when the run finishes.
block.NumInputPorts = 1;
block.NumOutputPorts = 0;
block.SetPreCompInpPortInfoToDynamic;
block.InputPort(1).DirectFeedthrough = true;
block.SampleTimes = [-1 0];
block.RegBlockMethod('Start',@start);
block.RegBlockMethod('Outputs',@sample);
block.RegBlockMethod('Terminate',@finish);
end

function start(block)
buffer('start',block);
end

function sample(block)
if block.IsMajorTimeStep
    buffer('sample',block);
end
end

function finish(block)
data = buffer('finish',block);
if isempty(data)
    return
end
name = get_param(bdroot(block.BlockHandle),'Name');
cols = size(data,2)/2;
x = data(:,1:cols);
y = data(:,cols+1:end);
switch name
    case 'lr5_1_2'
        window('LR5 1.2 - precision');
        w = get_param(name,'ModelWorkspace');
        d = evalin(w,'delta_values');
        digits = evalin(w,'digits_values');
        for i = 1:cols
            subplot(2,4,i);
            plot(x(:,i),y(:,i),'-','LineWidth',1.25);
            hold on;
            plot(x(1,i),y(1,i),'go',x(end,i),y(end,i),'rs');
            xlabel('x1'); ylabel('x2'); grid on;
            title(sprintf('delta = %g, %d digits',d(i),digits(i)));
        end
    case 'lr5_1_4'
        window('LR5 1.4 - phase comparison');
        w = get_param(name,'ModelWorkspace');
        d = evalin(w,'delta_values');
        for i = 1:4
            subplot(2,2,i);
            plot(x(:,i),y(:,i),'k--',x(:,i+4),y(:,i+4),'b-', ...
                x(:,i+8),y(:,i+8),'r-','LineWidth',1.2);
            grid on; xlabel('x1'); ylabel('x2');
            title(sprintf('delta = %g',d(i)));
            legend('No control','Target 2','Target 3','Location','best');
        end
    case 'lr5_2_vector'
        f = window('LR5 part 2 - static characteristic');
        axes('Parent',f,'Position',[.39 .13 .56 .78]);
        plot(x(end,:),y(end,:),'o-','LineWidth',1.2);
        grid on; xlabel('u'); ylabel('f(u)');
        uitable('Parent',f,'Units','normalized','Position',[.035 .13 .30 .78], ...
            'Data',[x(end,:)' y(end,:)'],'ColumnName',{'u','f(u)'}, ...
            'ColumnEditable',[false false]);
end
fprintf('%s: plot ready (%d sampled rows, %d pairs).\n',name,size(data,1),cols);
end

function f = window(name)
% replace the previous view of this particular subtask on each new run.
previous = findall(0,'Type','figure','Tag',name);
if ~isempty(previous)
    close(previous);
end
f = figure('Name',name,'Tag',name,'NumberTitle','off', ...
    'Position',[90 100 1120 670]);
end

function data = buffer(action,block)
% keep separate buffers when different models run in the same MATLAB session.
persistent streams
if isempty(streams)
    streams = containers.Map('KeyType','double','ValueType','any');
end
key = block.BlockHandle;
data = [];
switch action
    case 'start'
        streams(key) = struct('values',zeros(4096,block.InputPort(1).Dimensions), ...
            'count',0);
    case 'sample'
        s = streams(key);
        s.count = s.count+1;
        s.values(s.count,:) = block.InputPort(1).Data(:)';
        streams(key) = s;
    case 'finish'
        if isKey(streams,key)
            s = streams(key);
            data = s.values(1:s.count,:);
            remove(streams,key);
        end
end
end

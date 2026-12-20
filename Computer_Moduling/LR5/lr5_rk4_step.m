function next = lr5_rk4_step(state, delta, digits, h)
% take one shared RK4 step, then round the accepted state of each lane.
k1 = rates(state,delta);
k2 = rates(state+h*k1/2,delta);
k3 = rates(state+h*k2/2,delta);
k4 = rates(state+h*k3,delta);
next = state+h*(k1+2*k2+2*k3+k4)/6;
precision = [digits;digits];
for i = 1:numel(next)
    if next(i) ~= 0
        power = precision(i)-1-floor(log10(abs(next(i))));
        scale = 10^power;
        next(i) = round(next(i)*scale)/scale;
    end
end
end

function dz = rates(z,delta)
n = numel(delta);
x = z(1:n);
y = z(n+1:2*n);
B = x.*y./(1+0.4*x);
dz = [x-B-0.01*x.^2; -y+B-delta.*y.^2];
end

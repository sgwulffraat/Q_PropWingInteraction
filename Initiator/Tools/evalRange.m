function R = evalRange(W1,W2,SFC,dragPolar,S,V,density)

% n = 1024;
% dW = (W1 - W2)/n;
% W = W1;
% R = 0;
% for i = 1:n+1
%     CL = W / (0.5*density*V^2*S);
%     CD = dragPolar(1)*CL^2 + dragPolar(2);
%     R = R + V * (1/(SFC/3600)) * ...
%         (CL/CD) * (1/W) * dW;
%     W = W - dW;
% end

n = 1024;
dW = (W1 - W2)/n;
W = W1;
R = 0;
                        % SFC = [lbs/(hr*lbf)]
SFC = lb2kg(SFC);       % SFC = [kg/(hr*lb)]
SFC = 1/lbf2N(1/SFC);   % SFC = [kg/(hr*N)]
SFC = SFC/3600;         % SFC = [kg/(s*N)]
g = Atmosphere(0).Gravity;

for i = 1:n+1
    CL = W / (0.5*density*V^2*S);
    CD = dragPolar(1)*CL^2 + dragPolar(2);
    R = R + V * (1/(g*SFC)) * ...
        (CL/CD) * log(W/(W-dW));
    W = W - dW;
end


end
function [Ac, K] = SASdesign(obj,LTI,x,LQR,CCD)
% This function used either the LQR design method or the full-state
% classical control feedback. For the LQR the weights for the matrices are
% all design variables. This increases slightly the computational time but makes the
% optimization much more consistent and robust.
if LQR
    sys = ss(LTI.ShortPeriod.A, LTI.ShortPeriod.B, LTI.ShortPeriod.C, LTI.ShortPeriod.D);
    Q = [x(4), 0;
         0, x(5)];
    R = x(3)*[1];
    N = 0;                                                                     
    [K,~,~] = lqry(sys,Q,R,N);
    %% Calculation of updated matrix
    Ac = (LTI.ShortPeriod.A - LTI.ShortPeriod.B*K);
elseif CCD
    K = [x(3) x(4)];
   %% Calculation of updated matrix
    Ac = (LTI.ShortPeriod.A - LTI.ShortPeriod.B*K);
    
end
end


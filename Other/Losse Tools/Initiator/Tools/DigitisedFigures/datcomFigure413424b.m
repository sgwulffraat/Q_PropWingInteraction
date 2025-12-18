function [C1,C2] = datcomFigure413424b(taper)
% Taper ratio correction factors
% from Datcom figure 4.1.3.4-24b
% if taper < 0.25
%     C1 = -9*taper^2 + 4.25*taper;
% elseif taper < 0.5
%     C1 = -1.3333*taper^2 + 0.2*taper + 0.5333;
% else
%     C1 = 0.4774*taper^2 - 1.294*taper + 0.8196;
% end
% if taper < 0.4
%     C2 = -40.418*taper^3 + 25.501*taper^2 - 0.9834*taper;
% else
%     C2 = 3.125*taper^3 - 6.25*taper^2 + 3.375*taper + 0.55;
% end

load('Datcom413424b.mat')

C1 = interp1(TaperC1,C1,taper);
C2 = interp1(TaperC2,C2,taper);

end
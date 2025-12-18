function out = calc_temp(cdev,in)
%% Setup of variables
AllEngines = cdev.Aircraft.findPart('Engine');
ne   =  length(AllEngines);
E    =  AllEngines{1};

Sref = cdev.Aircraft.Reference.Area;

%% Output
out.T   = in.P / in.Vinf;
out.CT  = out.T/(in.qinf*cdev.Aircraft.Reference.Area);

out.DV  = in.Vinf * (sqrt(1+out.CT*(Sref/(E.FanDiameter^2*pi/4)))-1);
out.Ds  = E.FanDiameter*sqrt((in.Vinf+0.5*out.DV)/(in.Vinf+out.DV));

out.VS  = in.Vinf+out.DV;
out.qs  = 0.5*in.Atm.Density*out.VS^2;


end 
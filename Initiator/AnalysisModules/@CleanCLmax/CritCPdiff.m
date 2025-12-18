function [CriticalDifference] = CritCPdiff(obj,Re,Mach)

% This function determines the critical pressure difference at stall.

% Input:
% - Effective Mach number (based on downwash angle)
% - Effective Reynolds number (based on downwash angle)

% Output:
% - Critical Pressure Difference


Rex = Re;
load('PDR')
if Rex >1 && Rex<= 20
                      MachVec = [0.15 0.2 0.25];
                      y1 = interp1(MACH015(:,1),MACH015(:,2),Rex,'linear','extrap');
                      y2 = interp1(MACH02(:,1),MACH02(:,2),Rex,'linear','extrap');
                      y3 = interp1(MACH025(:,1),MACH025(:,2),Rex,'linear','extrap');         
                      y = [y1 y2 y3];
                      CPcrit= interp1(MachVec,y,Mach,'linear','extrap');
end

if Rex > 20
 CPcrit = 14;      
end

if    Rex >=0  && Rex <= 1    
CPcrit = min(MACH015(:,2));
end


CriticalDifference = CPcrit;

end
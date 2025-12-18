function out = ProcessPowerOff(obj,in)
% Processing of the flow properties for the HSE module
% Syntax:
% out = ProcessPowerOff(obj,in)
% Breakdown of input and output
% obj   =   HSE object
% in    =   cases{i} object of flight phase CL and alpha (AVL result)
% out   =   struct containing power-off properties of lift, lift
%           coefficient and angle of attack, as well as downwash 
%% Collect parts
%Wing = obj.Aircraft.Parts.MainWing;
Sref = obj.Aircraft.Reference.Area;
bref = obj.Aircraft.Reference.Area;
%Tail = obj.Aircraft.Parts.HorizontalStabiliser;
%% Calculate lift
% Per-part lift coefficient and aoa
out.CLw  = 2*[in.Flow{1}.Surfaces.MainWing.CL, in.Flow{2}.Surfaces.MainWing.CL];
out.CLh  = 2*[in.Flow{1}.Surfaces.HorizontalStabiliser.CL, in.Flow{2}.Surfaces.HorizontalStabiliser.CL];
out.aoa  = [in.Flow{1}.Alpha, in.Flow{2}.Alpha];
% Lift of the objects and total aircraft
out.Lw   = out.CLw * in.qinf * Sref;
out.Lh   = out.CLh * in.qinf * Sref;
out.L    = out.Lw + out.Lh;
% Lift gradient of the surfaces
out.CLaw = (out.CLw(2) - out.CLw(1))/(out.aoa(2) - out.aoa(1));
out.CLah = (out.CLh(2) - out.CLh(1))/(out.aoa(2) - out.aoa(1));
%% Downwash due to lift coefficient
% Streamtube theory (see Bouquet&Vos paper Eq. 14)
out.epsw =  asind((2*out.CLw) ./ (bref^2/Sref*pi));
out.epsh =  asind((2*out.CLh) ./ (bref^2/Sref*pi));     
% Gradient of downwash angle
out.dewdCL = (out.epsw(2) - out.epsw(1))/(out.CLw(2) - out.CLw(1)); 
out.dehdCL = (out.epsh(2) - out.epsh(1))/(out.CLh(2) - out.CLh(1)); 
end
function [setcase, Aero] = ProcessPropPower(obj,setcase,Aero)
%% Input is the case of flight, which is also outputted
%  Function determines the lift and downwash due to the presence of a slipstream
eng = obj.Aircraft.findPart('engine');
engLocation = eng{1}.Location;

%% Check for presence of the slipstream per wing (1 = MW, 2 = HS)
for i = 1:2
    switch i
        case 1
            name = 'MainWing';
            geom = setcase.geom.wing;
        case 2
            name = 'HorizontalTail';
            geom = setcase.geom.tail;
    end
% Set reference and check for engine influence    
refWing = obj.Aircraft.findPart(name);
hasEngine = isequal(engLocation, refWing.Name);

%MH switched off prop power stuff, contains way too much beun
%not generic
% % % If engine affects wing, run LLT 
% % % Otherwise the power-off values remain in place
% % if isstruct(geom)
% %     out      = LLT(obj,setcase,refWing.Type);
% %     temp.L   = out.L;
% %     temp.eps_e = out.eps_s*ones(size(temp.L));
% % else 
    switch i
        case 1
        temp.L = setcase.PowerOff.Lw;
        case 2
        temp.L = setcase.PowerOff.Lh;
    end
    temp.eps_e = zeros(size(temp.L));
% % end
% Process the new values to gradients
temp.CL  = temp.L/(setcase.qinf*obj.Aircraft.Reference.Area); 
temp.CLa = (temp.CL(2) - temp.CL(1)) / ...
           (setcase.PowerOff.aoa(2) - setcase.PowerOff.aoa(1));
       % Engine lift and the resulting downwash for the relevant wing section
       if hasEngine
           [temp.dCNda, temp.dtda] = PropNormalForce(obj,setcase);
           temp.CLT   = setcase.CT           * sind(setcase.PowerOff.aoa);
       else
           temp.dtda = zeros(1);
           temp.dCNda = zeros(1);
           temp.CLT  = zeros(size(temp.L));
       end
temp.CN    = rad2deg(temp.dCNda)  * sind(setcase.PowerOff.aoa);
temp.theta = rad2deg(temp.dtda)   * sind(setcase.PowerOff.aoa);
% Total power on lift determined by L-wing, T-vertical and N-force
temp.CLtotal  =  temp.CL + temp.CLT + temp.CN;

% Angles behind wing surface due to lift (eps), engine lift (eps_e) and normal
% force (theta)
% Save the processed variables in the relevant structure
    switch i
        case 1
            angle = setcase.PowerOff.aoa;
            temp.CLatotal =  diff(temp.CLtotal) / diff(angle);
            temp.eps = setcase.PowerOff.epsw;                     
            temp.dehda = diff((temp.eps + temp.eps_e))/sum(setcase.PowerOff.aoa);
            temp.ahdaw = temp.dehda + temp.dtda;
            setcase.PowerOn.Wing = temp;
        case 2
            angle = setcase.PowerOff.aoa*temp.ahdaw - temp.eps_e;
            temp.CLatotal =  diff(temp.CLtotal) / diff(angle);
            if isstruct(geom)
                temp.VhVPower = (setcase.DV + setcase.Vinf)/setcase.Vinf;
            else
                temp.VhVPower = Aero.VhV;
            end
            setcase.PowerOn.Tail = temp;
    end
end
%% Save aerodynamics to the Aero-struct to be used in tail sizing
switch setcase.FlightMode
    case 'Takeoff'
        Aero.Prop.CLa.Wing.Takeoff     = rad2deg(setcase.PowerOff.CLaw);
        Aero.Prop.CLa.Tail.Takeoff     = rad2deg(setcase.PowerOff.CLah);
        Aero.Prop.CLa.Wing.TakeoffPower= rad2deg(setcase.PowerOn.Wing.CLatotal);
        Aero.Prop.CLa.Tail.TakeoffPower= rad2deg(setcase.PowerOn.Tail.CLatotal);
        Aero.VhVPower.Takeoff          = setcase.PowerOn.Tail.VhVPower;
        Aero.Prop.Slip.Geom.Takeoff    = setcase.geom;
        Aero.Prop.Slip.DAHDA.Takeoff   = setcase.PowerOn.Wing.ahdaw;
    case 'Landing'
        Aero.Prop.CLa.Wing.Landing     = rad2deg(setcase.PowerOff.CLaw);
        Aero.Prop.CLa.Tail.Landing     = rad2deg(setcase.PowerOff.CLah);
        Aero.Prop.CLa.Wing.LandingPower= rad2deg(setcase.PowerOn.Wing.CLatotal);
        Aero.Prop.CLa.Tail.LandingPower= rad2deg(setcase.PowerOn.Tail.CLatotal);
        Aero.VhVPower.Landing          = setcase.PowerOn.Tail.VhVPower;
        Aero.Prop.Slip.Geom.Landing    = setcase.geom;
        Aero.Prop.Slip.DAHDA.Landing   = setcase.PowerOn.Wing.ahdaw;
    case 'Cruise'
        Aero.Prop.CLa.Wing.Cruise      = rad2deg(setcase.PowerOff.CLaw);
        Aero.Prop.CLa.Tail.Cruise      = rad2deg(setcase.PowerOff.CLah);
        Aero.Prop.CLa.Wing.CruisePower = rad2deg(setcase.PowerOn.Wing.CLatotal);
        Aero.Prop.CLa.Tail.CruisePower = rad2deg(setcase.PowerOn.Tail.CLatotal);
        Aero.VhVPower.Cruise           = setcase.PowerOn.Tail.VhVPower;
        Aero.Prop.Slip.Geom.Cruise     = setcase.geom;
        Aero.Prop.Slip.DAHDA.Cruise    = setcase.PowerOn.Wing.ahdaw;
end
end
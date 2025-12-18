function [Cabins,CLout] = getCabins(obj,Cabins,CabinInput,IOOinput,NPA,TPA,CLin)
% Get the layout of the cabin and the consistent fuselage length.

% The method used here is created using quite some considerations. Mostly,
% the discrete steps in cabin length due to the addition/removal of seat
% rows had to be accounted for.
% As such, feasible results are logged and used as reference if the lengths
% start alternating. The mean of the input length and the last feasible
% length will be used to convergence on a mid-point.

% Select sizing cabin
nSizing = 1;

FuseFractions = diff(obj.ModuleInput.FuselageSections);

margin = 10^-6; % Has to be smaller then rounding decimals used in the
                % other functions of the Fuselage Configurator

CLout = zeros(size(CLin));
for n = 1:length(Cabins)
    
    % Select current cabin
    Cabin = Cabins{n};
    CL = CLin(n);
    
    % Initialize values
    CLbest = inf;
    CLlong = 0;
    CLprev = inf;
    stuck = 0;
    while true
        
        % Update fuselage for the sizing Cabin only
        if n==nSizing
            % Update global fuselage lengths
            FL = CL/FuseFractions(2);
            NL = FuseFractions(1)*FL;

            % Position cabin properly for pinching points
            Cabin.Position = [NL 0 IOOinput.Margins.Cargo/2+IOOinput.FloorOffset(1)];

            % x locations where the tapering/pinching starts
            Xpf = obj.ModuleInput.NoseShapeFactor*FL;
            Xpr = (1-obj.ModuleInput.TailShapeFactor)*FL;
        else
            % Set longitudinal position of Cabin
            shift = obj.ModuleInput.TopCabinShift*(CLsizing-CL);
            Cabin.Position = [NL+shift 0 (Cabins{n-1}.Position(3) + Cabins{n-1}.CabinHeight + IOOinput.Margins.Floor)];
            
        end

        % Length of pinched areas on this cabin
        Lpf = Xpf-Cabin.Position(1);
        Lpr = Xpr-Cabin.Position(1);

        % Number of seats in this cabin
        Cabin.NumPax = CabinInput.PaxDivision(n);

        % Generate cabin seat distribution
        [ Cabin, CLnew, feasible ] = obj.FillCabin(Cabin, CabinInput, Lpf, Lpr, NPA, TPA, CL);

        if obj.FCplotdebug
            obj.PlotCabin({Cabin});
            pause(0.5)
        end

        % Check for a feasible design. If so, is the design converged, or is
        % the difference with the closest infeasible design too small, then
        % convergence if finished. Always run once more for consistency.
        if feasible && ( abs(CLnew-CL)/CL <= margin || abs(CLprev-CL)/CL <= margin )
            if CLprev == CL
                break
            end
            CLprev = CL;
            continue
        end
        
        % If infeasible but longest, save it
        if ~feasible && CL>CLlong
            CLlong = CL;
        % If feasible and shortest, save it
        elseif feasible && CL<CLbest
            CLbest = CL;
        end
        
        % Take average of best results so far
        if CLlong~=0 && ~isinf(CLbest)
            if stuck>3
                % Only start doing so if the FillCabin 
                % does not converge on its own
                CLnew = (CLlong+CLbest)/2;
            else
                stuck = stuck+1;
            end
        end
        
        CLprev = CL;
        CL = CLnew;

    end
    
    % Basic properties
    Cabin.FloorArea = trapz(Cabin.x,Cabin.w);
    Cabin.CabinHeight = obj.ModuleInput.CabinHeight;
    
    % Write Cabin object to the cell array
    Cabins{n} = Cabin;
    
    % Log final CLs
    CLout(n) = CL;
    if n==nSizing
        CLsizing = CL;
    end
    
end


end

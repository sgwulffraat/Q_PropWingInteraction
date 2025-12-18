function geom = SlipSection(obj,ref,incase)
% Syntax:
% geom = SlipSection(obj,ref,incase)
% Input:
% obj       =   HSE object
% ref       =   Reference wing object (main wing or Htail)
% incase    =   Flight phase case
% Output: 
% geom      =   Geometry containing slipstream effects
%% Settings
% Set engine and reference geometry
Eng = incase.Engine;
geom.AR = ref.Span^2 / ref.Area;
chord = getChords(ref);

% Cycle through engine slipstreams
for i = 1:length(incase.DS)
    slipD = incase.DS(i);   % Diameter (contracted slipstream)
    slipR = slipD / 2;      % Radius
    % Obtain the positions of the engine 
    prop.position(2) = abs(Eng.Position(2));
    % Outer effective position
    prop.position(1) = prop.position(2) - slipR;
    prop.position(3) = prop.position(2) + slipR;
    % If engine is on reference surface, determine the location directly
    if isequal(Eng.Location,ref.Name)
        spanfrac = prop.position(2)/(ref.Span/2);
        enginePoint = ref.getPosOnLeadingEdge(min(spanfrac,1));
    else
        % Otherwise the HT is called as reference location
        newref = obj.Aircraft.Parts.HorizontalStabiliser;
        spanfrac = prop.position(2)/(newref.Span/2);
        enginePoint = newref.getPosOnLeadingEdge(min(spanfrac,1));
    end
    % Determine vertical separation between slipstream affecting surface and
    % the engine position
    vsep = abs(enginePoint(3) - Eng.Position(3));
    
    % Check if interference is present at all and return NaN if not
    if vsep > slipR || prop.position(1) >= ref.Span/2 || slipR == 0
        disp(horzcat('Slipstream does not interfere with ',ref.Name))
        geom = nan();
    else % determine span locations of outer slipstream effect
        bs.init = slipD * sqrt(1-((2*vsep)/slipD)^2);
        bs.end  = prop.position(2) + bs.init/2;
        bs.length = min(ref.Span/2 - bs.end,0);
        % Collect in geom
        geom.b.end(i) = bs.end + bs.length;
        geom.b.slip(i) = bs.init + bs.length;
        geom.b.start(i) = geom.b.end(i) - geom.b.slip(i);
        % Set spanvector, check for kink
        if size(ref.Sections,2) > 2
            spanvec = [0, ref.Span/2*ref.Kink, ref.Span/2];
        else
            spanvec = [0, ref.Span/2];
        end
        % Use to interpolate the chord at the edge of slipstrean effect 
        c.start = interp1(spanvec,chord,geom.b.start(i));
        c.end   = interp1(spanvec,chord,geom.b.end(i));
        % Final mean chord of the affected section
        geom.c(i) = (c.start + c.end)/2;
        
        % Repeat for incidence angle
        inc.start = interp1(spanvec,ref.Twists,geom.b.start(i));
        inc.end   = interp1(spanvec,ref.Twists,geom.b.end(i));
        geom.inc(i) = (inc.start + inc.end)/2;
        
        % Determine affected surface area
        geom.S(i) = 2*geom.b.slip(i)*geom.c(i);
        % And slipstream aspect ratio
        geom.ARs(i) = geom.b.slip(i)^2/geom.S(i);
        % To determine effective aspect ratio (Vos&Bouquet Eq. 11)
        geom.AReff(i) = geom.ARs(i) + (geom.AR(i) - geom.ARs(i)) .* ...
                        (incase.Vinf/incase.VS)^(geom.AR(i) - geom.ARs(i));
    end
end
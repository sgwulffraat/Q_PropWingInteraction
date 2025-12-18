%% Function to extend a laminate according to the design rules
% In this function an initial laminate is changed by adding/replacing a ply
% to further improve it. This is done so that the improved laminate can be
% used for optimization. The routine here aims to improve a laminate's
% shear strength while maintaining or increasing its thickness and without
% degrading its shear buckling resistance.

% input
% layupshort: short notation of laminate suitable for Stringers.getLayup function
% midply: angle of the midply (either 0, 90 or NaN) which is suitable
%         for the Stringers.getLayup function
% tply: thickness of the ply
% perc10Rule: exact percentage used for the '10% rule'
% maxtplystacks: maximum thickness of same ply stack
% Bcrip: boolean on crippling considerations
% B45outside: boolean on whether +/-45's are required at the outside of the
%             laminate
% Bfast: boolean on fastening considerations

% output
% newlayupshort: short notation of laminate suitable for Stringers.getLayup function
% newmidply: angle of the midply (either 0, 90 or NaN) which is suitable
%            for the Stringers.getLayup function
% newlayup: the complete new lay-up that has been found

function [newlayupshort newmidply newlayup] = ...
     addPly_NxyStrength(layupshort,midply,tply,perc10Rule,maxtplystacks,...
                                                    Bcrip,B45outside,Bfast)

% Get a vector with the full lay-up of the laminate
layup = Stringers.getLayup(layupshort,midply,'b','s');

%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% Check initial laminate
%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%

% Check the laminate that has been given in for design rules
Bcheck = Plates.checkLaminate_plate(layupshort,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);

% Stop program if the initial laminate does not comply
if Bcheck == 0
    disp(' ')
    disp('Execution stopped because initial laminate does not meet')
    disp('requirements.')
    keyboard
end

%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% Add a ply to the laminate
%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%-%
% In this section several attempts are made to add a ply to the laminate.
Bcheck = 0;

%-% STEP Ia %-%
% Try to replace a double zero stack by 45 pair
% determine ply stacks of 0's
q0 = diff([1 layupshort 1] == 0);
noZerosPlyStackShort = find(q0 == -1) - find(q0 == 1);

if max(noZerosPlyStackShort) >= 2
    [~,ind] = max(noZerosPlyStackShort);
    locs = find(q0 == 1);
    loc = locs(ind);
    if loc == 1
        layupshorttry = [45 layupshort(3:end)];
    elseif loc > 1 && loc < length(layupshort)-1
        layupshorttry = [layupshort(1:loc-1) 45 layupshort(loc+2:end)];
    elseif loc == length(layupshort)-1
        layupshorttry = [layupshort(1:end-2) 45];
    end   
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');             
            newlayupshort = layupshorttry;
            newmidply = midply;
            return
        end
end

%-% STEP Ib %-%
% Try to replace a double zero stack by 45 pair and add a zero degree
% midply

if midply ~= 0
    midplytry = 0;

    % determine ply stacks of 0's
    q0 = diff([1 layupshort 1] == 0);
    noZerosPlyStackShort = find(q0 == -1) - find(q0 == 1);

    if max(noZerosPlyStackShort) >= 2
        [~,ind] = max(noZerosPlyStackShort);
        locs = find(q0 == 1);
        loc = locs(ind);
        if loc == 1
            layupshorttry = [45 layupshort(3:end)];
        elseif loc > 1 && loc < length(layupshort)-1
            layupshorttry = [layupshort(1:loc-1) 45 layupshort(loc+2:end)];
        elseif loc == length(layupshort)-1
            layupshorttry = [layupshort(1:end-2) 45];
        end   
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
            % if the laminate meets all requirements then end the function
            if Bcheck == 1
                newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');             
                newlayupshort = layupshorttry;
                newmidply = midplytry;
                return
            end
    end
end

%-% STEP Ic %-%
% Try to replace a double ninety stack by 45 pair
% determine ply stacks of 90's
q90 = diff([1 layupshort 1] == 90);
noNintsPlyStackShort = find(q90 == -1) - find(q90 == 1);

if max(noNintsPlyStackShort) >= 2
    [~,ind] = max(noNintsPlyStackShort);
    locs = find(q90 == 1);
    loc = locs(ind);
    if loc == 1
        layupshorttry = [45 layupshort(3:end)];
    elseif loc > 1 && loc < length(layupshort)-1
        layupshorttry = [layupshort(1:loc-1) 45 layupshort(loc+2:end)];
    elseif loc == length(layupshort)-1
        layupshorttry = [layupshort(1:end-2) 45];
    end   
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');             
            newlayupshort = layupshorttry;
            newmidply = midply;
            return
        end
end

%-% STEP Id %-%
% Try to replace a double ninety stack by 45 pair and add a ninety degree
% midply

if midply ~= 0
    midplytry = 90;

    % determine ply stacks of 90's
    q90 = diff([1 layupshort 1] == 90);
    noNintsPlyStackShort = find(q90 == -1) - find(q90 == 1);

    if max(noNintsPlyStackShort) >= 2
        [~,ind] = max(noNintsPlyStackShort);
        locs = find(q90 == 1);
        loc = locs(ind);
        if loc == 1
            layupshorttry = [45 layupshort(3:end)];
        elseif loc > 1 && loc < length(layupshort)-1
            layupshorttry = [layupshort(1:loc-1) 45 layupshort(loc+2:end)];
        elseif loc == length(layupshort)-1
            layupshorttry = [layupshort(1:end-2) 45];
        end   
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
            % if the laminate meets all requirements then end the function
            if Bcheck == 1
                newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');             
                newlayupshort = layupshorttry;
                newmidply = midplytry;
                return
            end
    end
end

%-% STEP Ie %-%
% Try to add a ninety degree ply as a midply
if isnan(midply) % no midply in laminate
    layupshorttry = layupshort;    
    midplytry = 90; % add a ninety degree midply
    
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);

    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
end

%-% STEP If %-%
% Try to add a zero degree ply as a midply
if isnan(midply) % no midply in laminate
    layupshorttry = layupshort;    
    midplytry = 0; % add a zero degree midply
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);

    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midplytry;
        return
    end
end

%-% STEP IIa %-%
% Try to replace a zero ply by a 45 pair and delete the midply
locs0 = find(layupshort == 0);
i = 1;

if ~isnan(midply)
    midplytry = NaN;
    while Bcheck == 0 && i <= length(locs0)
        if locs0(i) == 1
            layupshorttry = [45 layupshort(2:end)];
        elseif locs0(i) > 1 && locs0(i) < length(layupshort)
            layupshorttry = [layupshort(1:locs0(i)-1) 45 ...
                                               layupshort(locs0(i)+1:end)];
        elseif locs0(i) == length(layupshort)
            layupshorttry = [layupshort(1:end-1) 45];
        end
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
    i = i+1;
    end
end

%-% STEP IIb %-%
% Try to replace a zero ply by a 45 pair
locs0 = find(layupshort == 0);
i = 1;

while Bcheck == 0 && i <= length(locs0)
    if locs0(i) == 1
        layupshorttry = [45 layupshort(2:end)];
    elseif locs0(i) > 1 && locs0(i) < length(layupshort)
        layupshorttry = [layupshort(1:locs0(i)-1) 45 ...
                                              layupshort(locs0(i)+1:end)];
    elseif locs0(i) == length(layupshort)
        layupshorttry = [layupshort(1:end-1) 45];
    end
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
i = i+1;
end

%-% STEP IIc %-%
% Try to replace a zero ply by a 45 pair and add a zero degree midply
if midply ~= 0
    midplytry = 0;
    locs0 = find(layupshort == 0);
    i = 1;

    while Bcheck == 0 && i <= length(locs0)
        if locs0(i) == 1
            layupshorttry = [45 layupshort(2:end)];
        elseif locs0(i) > 1 && locs0(i) < length(layupshort)
            layupshorttry = [layupshort(1:locs0(i)-1) 45 ...
                                               layupshort(locs0(i)+1:end)];
        elseif locs0(i) == length(layupshort)
            layupshorttry = [layupshort(1:end-1) 45];
        end
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
    i = i+1;
    end  
end

%-% STEP IId %-%
% Try to replace a single ninety ply by a 45 pair from the inside to the
% outside and delete the midply
if ~isnan(midply)
    midplytry = NaN;
    locs90 = find(layupshort == 90);
    i = length(locs90);

    while Bcheck == 0 && i > 0
        if locs90(i) == 1
            layupshorttry = [45 layupshort(2:end)];
        elseif locs90(i) > 1 && locs90(i) < length(layupshort)
            layupshorttry = [layupshort(1:locs90(i)-1) 45 ...
                                              layupshort(locs90(i)+1:end)];
        elseif locs90(i) == length(layupshort)
            layupshorttry = [layupshort(1:end-1) 45];
        end
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
    i = i-1;
    end
end

%-% STEP IIe %-%
% Try to replace a single ninety ply by a 45 pair from the inside to the
% outside

locs90 = find(layupshort == 90);
i = length(locs90);

while Bcheck == 0 && i > 0
    if locs90(i) == 1
        layupshorttry = [45 layupshort(2:end)];
    elseif locs90(i) > 1 && locs90(i) < length(layupshort)
        layupshorttry = [layupshort(1:locs90(i)-1) 45 ...
                                              layupshort(locs90(i)+1:end)];
    elseif locs90(i) == length(layupshort)
        layupshorttry = [layupshort(1:end-1) 45];
    end
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                      perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
i = i-1;
end

%-% STEP IIf %-%
% Try to replace a single ninety ply by a 45 pair and add a ninety ply as
% midply
if isnan(midply) || midply == 0
    midplytry = 90;
    locs90 = find(layupshort == 90);
    i = 1;

    while Bcheck == 0 && i <= length(locs90)
        if locs90(i) == 1
            layupshorttry = [45 layupshort(2:end)];
        elseif locs90(i) > 1 && locs90(i) < length(layupshort)
            layupshorttry = [layupshort(1:locs90(i)-1) 45 ...
                                              layupshort(locs90(i)+1:end)];
        elseif locs90(i) == length(layupshort)
            layupshorttry = [layupshort(1:end-1) 45];
        end
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % if the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
    i = i+1;
    end
end

%-% STEP IIIa %-%
% Try to add a pair of 45's from the inside to the outside and delete the
% midply
if ~isnan(midply)
    midplytry = NaN;
    i = 1;

    % While-loop to try every location from middle to the outside
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
        i = i+1;
    end
end

%-% STEP IIIb %-%
% Try to add a pair of 45's from the inside to the outside
i = 1;

% While-loop to try every location from middle to the outside
while Bcheck == 0 && i <= length(layupshort)
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 45];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [45 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end

%-% STEP IV %-%
% Try to add a ninety ply from the inside to the outside
i = 1;

% While-loop to try every location from middle to the outside
while Bcheck == 0 && i <= length(layupshort)
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 90];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [90 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end

%-% STEP V %-%
% Try to add a zero ply from the inside to the outside
i = 1;

% While-loop to try every location from middle to the outside
while Bcheck == 0 && i <= length(layupshort)
    if i == 1           % add ply between at middle position
        layupshorttry = [layupshort 0];
    elseif i == length(layupshort)% add ply at most outer position
        layupshorttry = [0 layupshort];
    else % add ply between outer and middle position
        ind = length(layupshort)-i+1;
        layupshorttry = [layupshort(1:ind) 0 layupshort(ind+1:end)];
    end
    % Check the laminate that has been given in for design rules
    Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % If the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
        newlayupshort = layupshorttry;
        newmidply = midply;
        return
    end
    i = i+1;
end

%-% STEP VIa %-%
% Try to add a ninety and a zero ply from the inside to the outside in
% different combinations (0 as midply, 90 as midply, none as midply)
i = 1;

if isnan(midply)
    % add ninety and zero midply
    midplytry = 0;
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 90];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [90 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 90 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
        i = i+1;
    end    

    % add zero and a 90 midply
    midplytry = 90;
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 0];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [0 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 0 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
        i = i+1;
    end    
    
else
    % add a pair of 90/0
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 90 0];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [90 0 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 90 0 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midply;
            return
        end
        i = i+1;
    end    
end

%-% STEP VIb %-%
% Try to add a ninety ply and a 45 pair from the inside to the outside in
% different combinations (90 as midply, none as midply)
i = 1;

if isnan(midply) || midply == 0
    % add 45 pair and ninety midply
    midplytry = 90;
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
        i = i+1;
    end    
else
    % add a pair of 90/45
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 90 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [90 45 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry =[layupshort(1:ind) 90 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midply;
            return
        end
        i = i+1;
    end    
end

%-% STEP VIc %-%
% Try to add a zero ply and a 45 pair from the inside to the outside in
% different combinations (0 as midply, none as midply)
i = 1;

if isnan(midply) || midply == 90
    % add 45 pair and zero midply
    midplytry = 0;
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
        i = i+1;
    end    
else
    % add a pair of 45/0
    while Bcheck == 0 && i <= length(layupshort)
        if i == 1           % add ply between at middle position
            layupshorttry = [layupshort 45 0];
        elseif i == length(layupshort)% add ply at most outer position
            layupshorttry = [45 0 layupshort];
        else % add ply between outer and middle position
            ind = length(layupshort)-i+1;
            layupshorttry = [layupshort(1:ind) 45 0 layupshort(ind+1:end)];
        end
        % Check the laminate that has been given in for design rules
        Bcheck = Plates.checkLaminate_plate(layupshorttry,midply,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midply,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midply;
            return
        end
        i = i+1;
    end    
end

% Send error if no ply could be added after all these steps
disp(' ')
disp('Error!')
disp('For some reason a ply could not be added to the laminate.')

newlayup = layup;
newlayupshort = layupshort;
newmidply = midply;

return
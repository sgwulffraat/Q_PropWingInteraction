%% Function to extend a laminate according to the design rules
% In this function an initial laminate is changed by adding/replacing a ply
% to further improve it. This is done so that the improved laminate can be
% used for optimization. The routine here aims to improve a laminate's D22
% values while ALWAYS INCREASING its thickness.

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
          addPly_D22adj(layupshort,midply,tply,perc10Rule,maxtplystacks,...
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

%-% STEP 1 %-%
% Add a ninety ply as midply, or else a zero ply as midply
if isnan(midply)
    % Try the ninety midply
    midplytry = 90;
    
    Bcheck = Plates.checkLaminate_plate(layupshort,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshort,midply,'b','s');
        newlayupshort = layupshort;
        newmidply = midplytry;
        return
    end
    
    % Try the zero midply
    midplytry = 0;
    
    Bcheck = Plates.checkLaminate_plate(layupshort,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
    % if the laminate meets all requirements then end the function
    if Bcheck == 1
        newlayup = Stringers.getLayup(layupshort,midply,'b','s');
        newlayupshort = layupshort;
        newmidply = midplytry;
        return
    end
end

%-% STEP 2 %-%
% Add a ninety ply from the outside to the inside and remove the midply
if ~isnan(midply)
    midplytry = NaN;
    
    i = 1;

    if Bcheck == 0
        while Bcheck == 0 && i <= length(layupshort)    
            if i==1                     % add ply at most outer position
                layupshorttry = [90 layupshort];
            elseif i==length(layupshort)% add ply at middle position
                layupshorttry = [layupshort 90];
            else                % add ply between outer and middle position
                layupshorttry = [layupshort(1:i-1) 90 layupshort(i:end)];
            end
            % Check the laminate that has been given in for design rules
            Bcheck = Plates.checkLaminate_plate(layupshorttry,midplytry,tply,...
                          perc10Rule,maxtplystacks,Bcrip,B45outside,Bfast);
            i=i+1;
        end
        % If the laminate meets all requirements then end the function
        if Bcheck == 1
            newlayup = Stringers.getLayup(layupshorttry,midplytry,'b','s');
            newlayupshort = layupshorttry;
            newmidply = midplytry;
            return
        end
    end
end

%-% STEP 3 %-%
% Add a ninety ply from the outside to the inside
i = 1;
while Bcheck == 0 && i <= length(layupshort)    
    if i==1                     % add ply at most outer position
        layupshorttry = [90 layupshort];
    elseif i==length(layupshort)% add ply at middle position
        layupshorttry = [layupshort 90];
    else                % add ply between outer and middle position
        layupshorttry = [layupshort(1:i-1) 90 layupshort(i:end)];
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
    i=i+1;
end

%-% STEP 4 %-%
% Replace zero ply by a 45 pair (with removal of midply)
if ~isnan(midply)
    midplytry = NaN;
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

%-% STEP 5 %-%
% Replace zero ply by a 45 pair (without removal of midply)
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

%-% STEP 6 %-%
% Add a zero ply from inside to outside (with removal of midply)
if ~isnan(midply)
    midplytry = NaN;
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

%-% STEP 7 %-%
% Add a zero ply from inside to outside (without removal of midply)
i = 1;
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

%-% STEP 8 %-%
% Add a 45 pair from inside to outside (with removal of midply)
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

%-% STEP 9 %-%
% Add a 45 pair from inside to outside (without removal of midply)
i = 1;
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

%-% STEP 10 %-%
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
    % add a pair of 90/0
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
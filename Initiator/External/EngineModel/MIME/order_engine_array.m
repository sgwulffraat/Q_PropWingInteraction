function engine = order_engine_array(engine)
%% Function to re-order "engine" array
% Limitations:
% Currently limited to a twin-flow (+ bleed) engine
%-----------------------
% Author data:
% H.A. Mulder, 2017-02-24
% halbemulder@gmail.com
%-----------------------

% Initialise lists
components1 = [];
components2 = [];
flows = [];
shafts = [];
frames = [];
components1_sort = {};
components2_sort = {};
flows_sort = {};
shafts_sort = {};
frames_sort = {};
components1_sorted = [];
components2_sorted = [];
flows_sorted = [];
shafts_sorted = [];
frames_sorted = [];
% Divide components into the appropriate types
for i=1:length(engine)
    if (isa(engine{i}, 'Axialcompressor') || isa(engine{i}, 'Axialturbine') || isa(engine{i}, 'Combustor') || isa(engine{i}, 'Duct') || isa(engine{i}, 'Inlet') || isa(engine{i}, 'Nozzle') || isa(engine{i}, 'Flowdivider') || isa(engine{i}, 'Fan_MIME')) && engine{i}.Flow == 1
        components1 = [components1; engine{i}.station_in, i];
        components1_sort{length(components1_sort)+1,1} = num2str(engine{i}.station_in);
    elseif (isa(engine{i}, 'Axialcompressor') || isa(engine{i}, 'Axialturbine') || isa(engine{i}, 'Combustor') || isa(engine{i}, 'Duct') || isa(engine{i}, 'Inlet') || isa(engine{i}, 'Nozzle') || isa(engine{i}, 'Flowdivider'))
        components2 = [components2; engine{i}.station_in, i];
        components2_sort{length(components2_sort)+1,1} = num2str(engine{i}.station_in);
    elseif isa(engine{i}, 'Flow')
        flows = [flows; engine{i}.number, i];
        flows_sort{length(flows_sort)+1,1} = num2str(engine{i}.number);
    elseif isa(engine{i}, 'Shaft')
        shafts = [shafts; engine{i}.number, i];
        shafts_sort{length(shafts_sort)+1,1} =num2str(engine{i}.number);
    elseif isa(engine{i}, 'Frame');
        frames = [frames; engine{i}.station, i];
        frames_sort{length(frames_sort)+1,1} = num2str(engine{i}.station); % Sort on station number (as x location is not yet available upon initialisation)
    else
        warning(['Component ' engine{i}.name ' is of an unrecognised type. Please check type or adapt "order_engine_array.m" lines 28-45.'])
        pause
    end
end

% Extract and sort components
components1_sort = sort(components1_sort);
components2_sort = sort(components2_sort);
flows_sort = sort(flows_sort);
shafts_sort = flipud(sort(shafts_sort));
frames_sort = sort(frames_sort);

for i=1:length(components1_sort)
    for j=1:size(components1,1)
        if strcmp(components1_sort{i}, num2str(components1(j,1)))
            components1_sorted(i,:)= components1(j,:);
        end
    end
end

for i=1:length(components2_sort)
    for j=1:size(components2,1)
        if strcmp(components2_sort{i}, num2str(components2(j,1)))
            components2_sorted(i,:)= components2(j,:);
        end
    end
end

for i=1:length(flows_sort)
    for j=1:size(flows,1)
        if strcmp(flows_sort{i}, num2str(flows(j,1)))
            flows_sorted(i,:)= flows(j,:);
        end
    end
end

for i=1:length(shafts_sort)
    for j=1:size(shafts, 1)
        if strcmp(shafts_sort{i}, num2str(shafts(j,1)))
            shafts_sorted(i,:)= shafts(j,:);
        end
    end
end

for i=1:length(frames_sort)
    for j=1:size(frames,1)
        if strcmp(frames_sort{i}, num2str(frames(j,1)))
            frames_sorted(i,:)= frames(j,:);
        end
    end
end

% Create new ordered array
new_order = [components1_sorted; components2_sorted; shafts_sorted; flows_sorted; frames_sorted];
for i=1:length(engine)
    engine_unsort{i} = copy(engine{1,i});
end
engine = {};
for i=1:length(new_order)
    engine{i} = engine_unsort{1,new_order(i,2)};
end


end
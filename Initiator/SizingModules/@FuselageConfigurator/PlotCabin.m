function fighandle =  PlotCabin(obj,cabins)

fighandle = obj.Controller.getFigure(71);
set(fighandle,'Name','Cabin planforms')
colours = [{[0 1 1]},{[225 183 11]/255},{[135 135 135]/255},{[1 0 0]}]; % cyan, dirty yellow, red
order = [{'FC'},{'BC'},{'ECP'},{'EC'}];

NC = length(cabins);
for counter = 1:NC
    cab = cabins{counter};
    handle = subplot(NC,1,counter);
    cla(handle)
    
    plot(cab.x, cab.w/2, 'k')
    hold on
    plot(cab.x, -cab.w/2, 'k')

    cls = fieldnames(cab.Classes);

    for i = 1:length(cls)
        class=cab.Classes.(cls{i});
        if isfield(class, 'SeatCoordinates')
            id = strcmp(cls{i},order);
            colour = colours{id};
           for k = 1:size(class.SeatCoordinates, 1)
               if k == 1
                   
               p(i) = plot(1,1,'s','color',colour);
               rectangle('Position', [class.SeatCoordinates(k,1) - class.seatingDim(3)/4 ...
                   class.SeatCoordinates(k,2)-class.seatingDim(1)/2 ...
                   class.seatingDim(3)/2 ...
                   class.seatingDim(1)], 'EdgeColor', colour);
               else
                    rectangle('Position', [class.SeatCoordinates(k,1) - class.seatingDim(3)/4 ...
                   class.SeatCoordinates(k,2)-class.seatingDim(1)/2 ...
                   class.seatingDim(3)/2 ...
                   class.seatingDim(1)], 'EdgeColor', colour);
               end
           end
        end
    end
    axis equal

    for i = 1:length(cab.PlotGL)
        if i ==1
            if length(cab.PlotGL{i}) == 2
                p(end+1) = fill(cab.PlotGL{i}{1}, cab.PlotGL{i}{2}, 'g');
            else
                p(end+1) = rectangle('Position', cab.PlotGL{i}, 'FaceColor', 'g');
            end
        else
            if length(cab.PlotGL{i}) == 2
                fill(cab.PlotGL{i}{1}, cab.PlotGL{i}{2}, 'g');
            else
                rectangle('Position', cab.PlotGL{i}, 'FaceColor', 'g');
            end
        end
    end
    for i = 1:length(cab.PlotExit)
        if i ==1
            p(end+1) = plot(cab.PlotExit{i}{1}, cab.PlotExit{i}{2}, 'b', 'LineWidth', 3);
        else
            plot(cab.PlotExit{i}{1}, cab.PlotExit{i}{2}, 'b', 'LineWidth', 3);
        end
    end
    title(['Cabin ' num2str(counter) ': Pax = ' num2str(cab.NumPax)])
end
legend(p,[cls',{'Galley and Lavatory'},{'Exits'}]);
hold off
pause(0.001);

end


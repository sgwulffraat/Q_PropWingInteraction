function Position = getGlobalNodePos(Model,GlobalNode)

Element = find(Model.NodalNodes==GlobalNode,1);

Position = Model.NodePositions(Element,:);

end
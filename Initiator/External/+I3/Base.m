classdef Base < I3.SimpleBase
    %BASE Base object with change invalidation.
    %
    %WIKI:classes/Base
    
    properties (Dependent)
        ChangeTracking  % Defaults to true. If set to false change tracking will be disabled
    end
    
    properties (Access = private)
        mChangeNotifiers
        mChangeListeners
        mHasChangeTracking = true
    end
    
    events
        Changed
    end
    

    methods
        function self = Base(varargin)
            self = self@I3.SimpleBase(varargin{:});
            if self.ChangeTracking
                self.setChangeListeners;
            end
        end
        
        function self = saveobj(self)
            self.clearListeners;
        end
        
        function tf = get.ChangeTracking(self)
            tf = self.mHasChangeTracking;
        end
        
        function set.ChangeTracking(self, enableTracking)
            self.clearListeners;
            if enableTracking
                self.setChangeListeners;
            end
            self.mHasChangeTracking = enableTracking;
        end
    end
    
    methods (Access = protected)
        % default invalidate function (nothing to do since Base class is empty)
        function invalidate(~)
            
        end
        
        % Handle listener clearing and setting when copying objects.
        function newCopy = copyElement(self)
            newCopy = copyElement@I3.SimpleBase(self);
            if newCopy.ChangeTracking
                % delete change listeners on new object
                newCopy.clearListeners;
                % Set listeners to the new object
                newCopy.setChangeListeners;
            end
        end
    end
    
    methods (Access = private)
        function setChangeListeners(self)
            % Set notifiers to trigger the Changed event
            metacls = metaclass(self);
            % Nnotifiers will be added to SetObservable properties
            isObservable = [metacls.PropertyList.SetObservable];
            props = metacls.PropertyList(isObservable);
            if ~isempty(props)
                self.mChangeNotifiers = struct;
                for idx = 1:length(props)
                    name = props(idx).Name;
                    self.mChangeNotifiers.(name) = self.addlistener(name, 'PostSet',...
                        @(~,~) self.propertyChanged(name));
                end
            end
            
            % Add listener to the Changed event to invalidate the object in case
            % of a change
            self.mChangeListeners = struct;
            self.mChangeListeners.self = self.addlistener('Changed', @(~,~) self.invalidate);
            
            % Add listeners to the Changed event of children objects
            for idx = 1:length(props)
                name = props(idx).Name;
                obj = self.(name);
                if isa(obj,'Base') && ~isempty(obj)
                    self.mChangeListeners.(name) = addlistener(obj, ...
                        'Changed', @(~,~) self.invalidate);
                end
            end
        end
        
        function propertyChanged(self, name)
            % This function is called by the notifiers and triggers the Changed
            % event.
            
            % If an object of class Base is assigned to a property, add a
            % listener to trigger the invalidate function.
            if isa(self.(name),'Base')
                self.mChangeListeners.(name) = addlistener(self.(name), ...
                        'Changed', @(~,~) self.notify('Changed'));
            end
            self.notify('Changed');
        end
        
        function clearListeners(self)
            if ~isempty(self.mChangeNotifiers)
                self.mChangeNotifiers = [];
            end
            if ~isempty(self.mChangeListeners)
                self.mChangeListeners = [];
            end
        end
    end
    
    methods (Static)
        function obj = loadobj(obj)
            % set the listeners again after the object is loaded.
            obj.setChangeListeners;
        end
    end
    
end

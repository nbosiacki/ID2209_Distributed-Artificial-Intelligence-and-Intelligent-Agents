/**
* Name: festival
* Based on the internal empty template. 
* Author: nicholasbosiacki
* Tags: 
*
*/




model festival

/* Insert your model definition here */

global {
    int n_guests_init <- 10;
    int n_info_center_init <- 1;
    
    int guest_max_val <- 30;
    int guest_max_change <- 3;
    
    infoCenter info_center ;
    store food_store ;
    store drink_store ;
    securityGuard security_guard;
    guest crazy_guest;
    
    bool one_crazy <- false;
    

    init {
        create guest number: n_guests_init {
        	// set ~half guests to have memory 
        	has_memory <- flip(0.5);
        }
        create infoCenter number: n_info_center_init {
        	info_center <- self;
        }
        create store number: 1 {
        	store_type <- "food";
        	color <- #green;
        	food_store <- self;
        }
        create store number: 1 {
        	store_type <- "drink";
        	color <- #blue;
        	drink_store <- self;
        }
        create store number: 2 {
        	store_type <- "misc";
        }
        
        create securityGuard number: 1 {
        	security_guard <- self;
        }
        
        ask info_center {
        	foodstore_location <- food_store.location;
        	drinkstore_location <- drink_store.location;
        }
        
    }
}

species generic_species skills: [moving]{
	// sets default values that inhereited by all of the other species
	float size <- 1.0 ;
    rgb color; 
    festival_cell my_cell <- one_of (festival_cell);

    aspect base {
        draw circle(size) color: color;
    }
}

species guest parent: generic_species {
	float speed <- 1.0;
	
	// sets target location for guest
	point target <- nil;
	bool seen_info <- false;
	
	// maximum state values
	int max_hunger <- guest_max_val;
	int max_thirst <- guest_max_val;
	int max_change <- guest_max_change;
	
	// init state values
	int hunger <- rnd(max_hunger);
	int thirst <- rnd(max_thirst);
	
	// state behavior variables
	bool hungry <- false;
	bool thirsty <- false;
	
	// memory related variables
	bool has_memory <- false;
	map<string, point> memory <- ["food_store"::nil, "drink_store"::nil];
	
	// distance variables
	point previous_location <- nil;
	float total_distance <- 0.0;
	
	// bad behavior variables
	bool lost_mind <- false;
	bool notifying_constable <- false;
	
	// gets called when guest is sated
	action waste_time {
		do wander;
		speed <- 1.0;
	}
	
	// gets called whenever guest has target (be it infocenter or store)
	action go_to_target {
		do goto target: self.target;
		speed <- 2.0;
	}
	
	// core loop for guests. reflexes get called at every time step
	reflex behave {
		// sends guest to infocenter if need to notify guard
		if (notifying_constable) {
			target <- info_center.location;
		}
		// if not notifying constable...
		
		// calls waste time if guest is sated
		if (hunger > 0 and thirst > 0) {
			hunger <- hunger - rnd(max_change);
			thirst <- thirst - rnd(max_change);
			do waste_time;
		}
		
		// next two conditions send guests with memories of store locations to relevant stores
		else if (hungry and (memory["food_store"] != nil)) {
			target <- memory["food_store"];
			do go_to_target;
		}
		else if (thirsty and (memory["drink_store"] != nil)) {
			target <- memory["drink_store"];
			do go_to_target;
		}
		
		// send hungry/thirsty guest to info_center if they've not been
		else if ( not seen_info ) {
			target <- info_center.location;
			do go_to_target;
		}
		
		// guests who have been to info_center move onto target
		else if (seen_info) {
			do go_to_target;
		}
		
		// handles behaviors when guest is at info_center
		if (self intersects info_center) {
			// asks infocenter to flag the constable if guest is notifying constable
			if notifying_constable {
				notifying_constable <- false;
				ask info_center {
					self.notify_constable <- true;
				}
			}
			// handles normal hunger/thirst target setting for guest at infocenter
			else {
				seen_info <- true;
				if (hunger <= 0) {
					ask info_center {
						myself.target <- self.foodstore_location;
					}
				}
				else if (thirst <= 0) {
					ask info_center {
						myself.target <- self.drinkstore_location;
					}
				}
				
			}
		}
		if (hunger <= 0) {
			hungry <- true;
		}
		
		if (thirst <= 0) {
			thirsty <- true;
		}
		
		if (self intersects food_store) {
			hunger <- max_hunger;
			hungry <- false;
			seen_info <- false;
			if (has_memory) {
				memory["food_store"] <- self.location;
			}
		}
		
		if (self intersects drink_store) {
			thirst <- max_thirst;
			thirsty <- false;
			seen_info <- false;
			if (has_memory) {
				memory["drink_store"] <- self.location;
			}
		}
		
		
	}

	// updates distance values for memory/no-memory comparisons
	reflex track_distance {
        if (previous_location != nil) {
            float distance_moved <- self distance_to previous_location;
            total_distance <- total_distance + distance_moved;
        }
        previous_location <- copy(location);
    }
    
    // chance to make guest lose mind at every time step if there isn't already a crazy guest
    reflex lose_mind {
    	if (not one_crazy) {
    		lost_mind <- flip(0.01);
    		if lost_mind {
    			write "One of the guests lost their mind!";
    			one_crazy <- true;
    			color <- #purple;
    			crazy_guest <- self;
    		}
    	}
    }
    
    // if guest is near the crazy guest, they will transition to notfifying the constable
	reflex check_for_crazies {
		if (crazy_guest != nil and self != crazy_guest and self distance_to crazy_guest < 1.0) {
			notifying_constable <- true;
		}
	}
}

species infoCenter parent: generic_species {
    float size <- 4.0 ;
    rgb color <- #red ;
    festival_cell my_cell <- one_of (festival_cell);
    
    // info_center knows the store locations by default, they get stored using "ask" in the global initi block
    point foodstore_location;
    point drinkstore_location;
    
    // when true the guard gets told to go kill crazy guest
    bool notify_constable <- false;

    init {
        location <- my_cell.location;
    }
 
 	// notifies constable to go kill
 	reflex notify {
 		if notify_constable {
 			ask security_guard {
 				self.notified <- true;
 			}
 			notify_constable <- false;
 		}
 		
 	}

    aspect base {
        draw square(size) color: color;
    }
}

species store parent: generic_species {
	float size <- 3.0 ;
    string store_type <- "misc" among: ["food", "drink", "misc"];
    rgb color <- #black;
    festival_cell my_cell <- one_of (festival_cell);

    init {
        location <- my_cell.location;
	}
    
    
    aspect base {
        draw square(size) color: color;
    }
}

species securityGuard parent: generic_species {
	rgb color <- #red;
	
	bool notified <- false;
	
	// gets called when guard not killing
	action waste_time {
		do wander;
		speed <- 1.0;
	}
	
	// gets called whenever guard has target guest
	action go_to_target {
		do goto target: crazy_guest.location;
		speed <- 2.0;
	}
	
	action kill_guest {
		ask crazy_guest {
			do die;
		}
		write "crazy guest has been killed by guard";
	}
	
	reflex behave {
		if (not notified) {
			do waste_time;
		}
		else {
			if (self intersects crazy_guest) {
				do kill_guest;
				notified <- false;
			}
			else {
				do go_to_target;
			}
		}
		
	}
	
	aspect base {
        draw circle(size) color: color;
    }
}

grid festival_cell width: 50 height: 50 neighbors: 4 {
	rgb color <- #green;
}

experiment festival type: gui {
    output {
        display main_display {
            grid festival_cell border: #black;
            species guest aspect: base;
            species infoCenter aspect: base;
            species store aspect: base;
            species securityGuard aspect: base;
        }
        
        monitor "distance travelled, with memory:" value: sum(guest where each.has_memory collect each.total_distance);
        monitor "average distance travelled, with memory:" value: mean(guest where each.has_memory collect each.total_distance);
        monitor "distance travelled, without memory:" value: sum(guest where !each.has_memory collect each.total_distance);
		monitor "average distance travelled, without memory:" value: mean(guest where !each.has_memory collect each.total_distance);
		
    }
}
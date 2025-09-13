#!/bin/bash
# Performance Mode Control Script
# Install as /usr/local/bin/performance

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running as root for set operations
check_root() {
    if [[ $EUID -ne 0 ]]; then
        echo -e "${RED}This operation requires root privileges${NC}"
        echo "Please run with sudo: sudo performance $1"
        exit 1
    fi
}

# Enable performance mode
enable_performance() {
    check_root "on"
    
    echo -e "${YELLOW}Enabling performance mode...${NC}"
    
    # Set governor to performance
    cpupower frequency-set -g performance 2>/dev/null || {
        # Fallback method if cpupower is not available
        for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
            echo "performance" > $cpu 2>/dev/null
        done
    }
    
    # Set energy performance preference
    for cpu in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
        echo "performance" > $cpu 2>/dev/null
    done
    
    # Enable turbo if available
    if [ -f /sys/devices/system/cpu/intel_pstate/no_turbo ]; then
        echo 0 > /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null
    fi
    
    echo -e "${GREEN}✓ Performance mode ENABLED${NC}"
    show_status
}

# Disable performance mode (set to balanced/powersave)
disable_performance() {
    check_root "off"
    
    echo -e "${YELLOW}Disabling performance mode...${NC}"
    
    # Set governor to powersave or ondemand
    cpupower frequency-set -g powersave 2>/dev/null || {
        # Fallback to ondemand if powersave not available
        cpupower frequency-set -g ondemand 2>/dev/null || {
            # Manual fallback
            for cpu in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
                if grep -q "powersave" ${cpu/governor/scaling_available_governors} 2>/dev/null; then
                    echo "powersave" > $cpu 2>/dev/null
                elif grep -q "ondemand" ${cpu/governor/scaling_available_governors} 2>/dev/null; then
                    echo "ondemand" > $cpu 2>/dev/null
                fi
            done
        }
    }
    
    # Set energy performance preference to balanced
    for cpu in /sys/devices/system/cpu/cpu*/cpufreq/energy_performance_preference; do
        echo "balance_performance" > $cpu 2>/dev/null
    done
    
    echo -e "${GREEN}✓ Performance mode DISABLED (set to power saving)${NC}"
    show_status
}

# Toggle performance mode
toggle_performance() {
    current=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)
    if [[ "$current" == "performance" ]]; then
        disable_performance
    else
        enable_performance
    fi
}

# Show current status
show_status() {
    echo -e "\n${YELLOW}=== Current CPU Status ===${NC}"
    
    # Current governor
    governor=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo "unknown")
    if [[ "$governor" == "performance" ]]; then
        echo -e "Governor: ${GREEN}$governor${NC}"
    else
        echo -e "Governor: ${YELLOW}$governor${NC}"
    fi
    
    # Current frequency
    if [ -f /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq ]; then
        cur_freq=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq)
        min_freq=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_min_freq)
        max_freq=$(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_max_freq)
        echo "Current Freq: $((cur_freq/1000)) MHz (Min: $((min_freq/1000)) MHz, Max: $((max_freq/1000)) MHz)"
    fi
    
    # Turbo status
    if [ -f /sys/devices/system/cpu/intel_pstate/no_turbo ]; then
        turbo=$(cat /sys/devices/system/cpu/intel_pstate/no_turbo)
        if [[ "$turbo" == "0" ]]; then
            echo -e "Turbo Boost: ${GREEN}Enabled${NC}"
        else
            echo -e "Turbo Boost: ${YELLOW}Disabled${NC}"
        fi
    fi
    
    # Energy performance preference
    if [ -f /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference ]; then
        epp=$(cat /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference 2>/dev/null)
        echo "Energy Preference: $epp"
    fi
    
    # Show all CPU governors
    echo -e "\nAll CPUs:"
    for i in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
        if [ -f "$i" ]; then
            cpu=$(echo $i | grep -o 'cpu[0-9]*')
            gov=$(cat $i)
            echo "  $cpu: $gov"
        fi
    done | column -c 80
}

# Show help
show_help() {
    echo "Performance Mode Control Tool"
    echo ""
    echo "Usage: performance [COMMAND]"
    echo ""
    echo "Commands:"
    echo "  on, enable      Enable performance mode"
    echo "  off, disable    Disable performance mode (set to powersave)"
    echo "  toggle          Toggle between performance and powersave"
    echo "  status, show    Show current CPU status"
    echo "  help            Show this help message"
    echo ""
    echo "Examples:"
    echo "  sudo performance on      # Enable performance mode"
    echo "  sudo performance off     # Disable performance mode"
    echo "  performance status       # Check current status"
    echo ""
    echo "Note: Changing modes requires sudo privileges"
}

# Main script logic
case "$1" in
    on|enable)
        enable_performance
        ;;
    off|disable)
        disable_performance
        ;;
    toggle)
        toggle_performance
        ;;
    status|show|"")
        show_status
        ;;
    help|-h|--help)
        show_help
        ;;
    *)
        echo -e "${RED}Unknown command: $1${NC}"
        echo "Use 'performance help' for usage information"
        exit 1
        ;;
    esac

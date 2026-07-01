'use client';

import React from 'react';
import { 
  Server, 
  Globe, 
  Database, 
  Mail, 
  Network, 
  FolderOpen, 
  HardDrive, 
  Cpu, 
  RefreshCw, 
  Terminal, 
  ShieldAlert, 
  DownloadCloud 
} from 'lucide-react';

export default function DashboardPage() {
  return (
    <div>
      {/* 1. TOP BAR NAVIGATION */}
      <div className="top-bar top-bar-custom">
        <div className="top-bar-left">
          <ul className="menu">
            <li className="menu-text">MedPanel</li>
          </ul>
        </div>
        <div className="top-bar-right">
          <ul className="menu">
            <li><a href="#" className="active-link">Dashboard</a></li>
            <li><a href="#">Servers</a></li>
            <li><a href="#">API Keys</a></li>
            <li><a href="#">Settings</a></li>
          </ul>
        </div>
      </div>

      <div className="grid-x">
        {/* 2. SIDEBAR MENU */}
        <div className="cell medium-2 sidebar-menu show-for-medium">
          <ul className="menu vertical">
            <li><a href="#" className="active"><Server size={18} /> Servers</a></li>
            <li><a href="#"><Globe size={18} /> Websites</a></li>
            <li><a href="#"><Database size={18} /> Databases</a></li>
            <li><a href="#"><Mail size={18} /> Mail Server</a></li>
            <li><a href="#"><Network size={18} /> DNS Manager</a></li>
            <li><a href="#"><FolderOpen size={18} /> File Manager</a></li>
            <li><a href="#"><DownloadCloud size={18} /> Cloud Backups</a></li>
          </ul>
        </div>

        {/* 3. MAIN MAIN DASHBOARD CONTENT */}
        <div className="cell medium-10" style={{ padding: '30px' }}>
          
          {/* Header Row */}
          <div className="grid-x align-middle align-justify" style={{ marginBottom: '30px' }}>
            <div className="cell auto">
              <h2 style={{ fontWeight: 600, fontSize: '1.75rem', margin: 0 }}>System Overview</h2>
              <p style={{ color: '#94a3b8', margin: '5px 0 0 0' }}>Manage virtual server nodes, Caddy routing, and databases.</p>
            </div>
            <div className="cell shrink">
              <button className="button primary" style={{ borderRadius: '6px', fontWeight: 600, margin: 0 }}>
                + Add New VPS Server
              </button>
            </div>
          </div>

          {/* 4. SYSTEM METRICS ROW */}
          <div className="grid-x grid-margin-x">
            <div className="cell small-12 medium-3">
              <div className="glass-card">
                <div className="grid-x align-middle">
                  <div className="cell auto">
                    <p style={{ color: '#94a3b8', fontSize: '0.85rem', fontWeight: 600, margin: 0, textTransform: 'uppercase' }}>CPU Average</p>
                    <h3 style={{ margin: '8px 0 0 0', fontWeight: 700, fontSize: '1.5rem' }}>34.2 %</h3>
                  </div>
                  <div className="cell shrink" style={{ background: 'rgba(99, 102, 241, 0.15)', padding: '12px', borderRadius: '8px', color: '#818cf8' }}>
                    <Cpu size={24} />
                  </div>
                </div>
              </div>
            </div>

            <div className="cell small-12 medium-3">
              <div className="glass-card">
                <div className="grid-x align-middle">
                  <div className="cell auto">
                    <p style={{ color: '#94a3b8', fontSize: '0.85rem', fontWeight: 600, margin: 0, textTransform: 'uppercase' }}>Memory Allocated</p>
                    <h3 style={{ margin: '8px 0 0 0', fontWeight: 700, fontSize: '1.5rem' }}>8.1 GB <span style={{ fontSize: '0.9rem', color: '#94a3b8', fontWeight: 400 }}>/ 16GB</span></h3>
                  </div>
                  <div className="cell shrink" style={{ background: 'rgba(16, 185, 129, 0.15)', padding: '12px', borderRadius: '8px', color: '#34d399' }}>
                    <HardDrive size={24} />
                  </div>
                </div>
              </div>
            </div>

            <div className="cell small-12 medium-3">
              <div className="glass-card">
                <div className="grid-x align-middle">
                  <div className="cell auto">
                    <p style={{ color: '#94a3b8', fontSize: '0.85rem', fontWeight: 600, margin: 0, textTransform: 'uppercase' }}>Hosted Websites</p>
                    <h3 style={{ margin: '8px 0 0 0', fontWeight: 700, fontSize: '1.5rem' }}>14 Sites</h3>
                  </div>
                  <div className="cell shrink" style={{ background: 'rgba(245, 158, 11, 0.15)', padding: '12px', borderRadius: '8px', color: '#fbbf24' }}>
                    <Globe size={24} />
                  </div>
                </div>
              </div>
            </div>

            <div className="cell small-12 medium-3">
              <div className="glass-card">
                <div className="grid-x align-middle">
                  <div className="cell auto">
                    <p style={{ color: '#94a3b8', fontSize: '0.85rem', fontWeight: 600, margin: 0, textTransform: 'uppercase' }}>Active Mailboxes</p>
                    <h3 style={{ margin: '8px 0 0 0', fontWeight: 700, fontSize: '1.5rem' }}>28 Accounts</h3>
                  </div>
                  <div className="cell shrink" style={{ background: 'rgba(239, 68, 68, 0.15)', padding: '12px', borderRadius: '8px', color: '#f87171' }}>
                    <Mail size={24} />
                  </div>
                </div>
              </div>
            </div>
          </div>

          {/* 5. SERVERS MANAGEMENT TABLE */}
          <div className="glass-card" style={{ padding: '0px', overflow: 'hidden' }}>
            <div style={{ padding: '20px 24px', borderBottom: '1px solid rgba(15, 23, 42, 0.06)' }}>
              <h4 style={{ fontWeight: 600, fontSize: '1.1rem', margin: 0 }}>Target Node Statuses</h4>
            </div>
            
            <div style={{ overflowX: 'auto' }}>
              <table style={{ background: 'transparent', margin: 0, border: 'none', width: '100%' }}>
                <thead>
                  <tr style={{ background: 'rgba(15, 23, 42, 0.02)', borderBottom: '1px solid rgba(15, 23, 42, 0.06)' }}>
                    <th style={{ color: '#64748b', fontWeight: 600, padding: '16px 24px' }}>Server Info</th>
                    <th style={{ color: '#64748b', fontWeight: 600, padding: '16px' }}>IP Address</th>
                    <th style={{ color: '#64748b', fontWeight: 600, padding: '16px' }}>Status</th>
                    <th style={{ color: '#64748b', fontWeight: 600, padding: '16px' }}>PHP Instances</th>
                    <th style={{ color: '#64748b', fontWeight: 600, padding: '16px' }}>Proxy Server</th>
                    <th style={{ color: '#64748b', fontWeight: 600, padding: '16px 24px', textAlign: 'right' }}>Actions</th>
                  </tr>
                </thead>
                <tbody style={{ border: 'none' }}>
                  <tr style={{ borderBottom: '1px solid rgba(15, 23, 42, 0.04)' }}>
                    <td style={{ padding: '16px 24px' }}>
                      <div style={{ fontWeight: 600 }}>Production Node 01</div>
                      <div style={{ fontSize: '0.8rem', color: '#64748b' }}>Ubuntu 22.04 LTS (4 vCPU / 16GB)</div>
                    </td>
                    <td style={{ padding: '16px', fontFamily: 'monospace', color: '#334155' }}>185.22.45.101</td>
                    <td style={{ padding: '16px' }}>
                      <span className="badge-status active">Active</span>
                    </td>
                    <td style={{ padding: '16px', color: '#334155' }}>
                      PHP 7.4 (isolated), PHP 8.3 (default)
                    </td>
                    <td style={{ padding: '16px' }}>
                      <span style={{ color: '#4f46e5', fontWeight: 600 }}>Caddy v2.7</span>
                    </td>
                    <td style={{ padding: '16px 24px', textAlign: 'right' }}>
                      <button className="button secondary small" style={{ margin: '0 4px', borderRadius: '4px' }}>
                        <Terminal size={14} style={{ marginRight: '6px', display: 'inline' }} /> Terminal
                      </button>
                      <button className="button alert small" style={{ margin: 0, borderRadius: '4px' }}>
                        <RefreshCw size={14} />
                      </button>
                    </td>
                  </tr>
                  <tr>
                    <td style={{ padding: '16px 24px' }}>
                      <div style={{ fontWeight: 600 }}>Development Testing VM</div>
                      <div style={{ fontSize: '0.8rem', color: '#64748b' }}>Debian 12 Bookworm (1 vCPU / 2GB)</div>
                    </td>
                    <td style={{ padding: '16px', fontFamily: 'monospace', color: '#334155' }}>192.168.1.50</td>
                    <td style={{ padding: '16px' }}>
                      <span className="badge-status offline">Offline</span>
                    </td>
                    <td style={{ padding: '16px', color: '#334155' }}>
                      PHP 8.2
                    </td>
                    <td style={{ padding: '16px' }}>
                      <span style={{ color: '#4f46e5', fontWeight: 600 }}>Caddy v2.7</span>
                    </td>
                    <td style={{ padding: '16px 24px', textAlign: 'right' }}>
                      <button className="button secondary small disabled" style={{ margin: '0 4px', borderRadius: '4px' }}>
                        <Terminal size={14} style={{ marginRight: '6px', display: 'inline' }} /> Terminal
                      </button>
                      <button className="button success small" style={{ margin: 0, borderRadius: '4px' }}>
                        <RefreshCw size={14} /> Start Node
                      </button>
                    </td>
                  </tr>
                </tbody>
              </table>
            </div>
          </div>

        </div>
      </div>
    </div>
  );
}
